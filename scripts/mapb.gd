class_name MapB
## ASCII 설계도(1글자 = 2x2 타일)를 실제 지형으로 만든다.

const TS := 16
# 이웃 비트: N1 NE2 E4 SE8 S16 SW32 W64 NW128 -> 타일 좌표
const BLOB := {0: Vector2i(3, 3), 1: Vector2i(3, 2), 4: Vector2i(0, 3), 5: Vector2i(4, 3), 7: Vector2i(0, 2), 16: Vector2i(3, 0), 17: Vector2i(3, 1), 20: Vector2i(4, 0), 21: Vector2i(4, 4), 23: Vector2i(4, 1), 28: Vector2i(0, 0), 29: Vector2i(4, 2), 31: Vector2i(0, 1), 64: Vector2i(2, 3), 65: Vector2i(7, 3), 68: Vector2i(1, 3), 69: Vector2i(8, 3), 71: Vector2i(6, 3), 80: Vector2i(7, 0), 81: Vector2i(7, 4), 84: Vector2i(8, 0), 85: Vector2i(8, 4), 87: Vector2i(9, 3), 92: Vector2i(6, 0), 93: Vector2i(9, 2), 95: Vector2i(6, 4), 112: Vector2i(2, 0), 113: Vector2i(7, 2), 116: Vector2i(5, 0), 117: Vector2i(10, 2), 119: Vector2i(9, 1), 124: Vector2i(1, 0), 125: Vector2i(8, 2), 127: Vector2i(6, 2), 193: Vector2i(2, 2), 197: Vector2i(5, 3), 199: Vector2i(1, 2), 209: Vector2i(7, 1), 213: Vector2i(10, 3), 215: Vector2i(8, 1), 221: Vector2i(9, 0), 223: Vector2i(6, 1), 241: Vector2i(2, 1), 245: Vector2i(5, 4), 247: Vector2i(5, 1), 253: Vector2i(5, 2), 255: Vector2i(1, 1)}

const T := "Backgrounds/Tilesets/"
# 이름: [시트, x, y, w, h, 막히는 아래쪽 줄 수, 문 열(-1 없음)]
const PROPS := {
	"tree_g": ["TilesetNature", 0, 0, 2, 2, 2, -1], "tree_p": ["TilesetNature", 2, 0, 2, 2, 2, -1], "tree_dead": ["TilesetNature", 4, 0, 2, 2, 2, -1], "tree_s1": ["TilesetNature", 8, 0, 2, 2, 2, -1], "tree_s2": ["TilesetNature", 10, 0, 2, 2, 2, -1],
	"tree_w": ["TilesetNature", 12, 0, 2, 2, 2, -1], "tree_pink": ["TilesetNature", 14, 0, 2, 2, 2, -1], "tree_o": ["TilesetNature", 16, 0, 2, 2, 2, -1],
	"big_p": ["TilesetNature", 0, 2, 4, 3, 2, -1], "big_g": ["TilesetNature", 4, 2, 4, 3, 2, -1], "big_w": ["TilesetNature", 8, 2, 4, 3, 2, -1], "big_pink": ["TilesetNature", 12, 2, 4, 3, 2, -1], "big_dead": ["TilesetNature", 0, 5, 4, 3, 2, -1], "big_s1": ["TilesetNature", 4, 5, 4, 3, 2, -1], "big_s2": ["TilesetNature", 8, 5, 4, 3, 2, -1],
	"sakura": ["TilesetNature", 0, 18, 3, 3, 1, -1], "oak": ["TilesetNature", 3, 18, 3, 3, 1, -1], "oak_w": ["TilesetNature", 6, 18, 3, 3, 1, -1], "oak_o": ["TilesetNature", 9, 18, 3, 3, 1, -1],
	"rock_b": ["TilesetNature", 13, 8, 2, 2, 2, -1], "rock_g": ["TilesetNature", 16, 8, 2, 2, 2, -1], "rock_b2": ["TilesetNature", 15, 10, 2, 2, 2, -1], "rock_g2": ["TilesetNature", 15, 14, 2, 2, 2, -1], "rock_t": ["TilesetNature", 21, 10, 2, 3, 2, -1], "rock_tg": ["TilesetNature", 21, 14, 2, 3, 2, -1],
	"snowrock": ["TilesetNature", 2, 12, 2, 2, 2, -1], "icerock": ["TilesetNature", 0, 12, 2, 2, 2, -1], "crystal_o": ["TilesetNature", 7, 14, 2, 2, 2, -1], "crystal_b": ["TilesetNature", 9, 14, 2, 2, 2, -1], "crystal_v": ["TilesetNature", 7, 16, 2, 2, 2, -1],
	"stump": ["TilesetNature", 2, 8, 2, 2, 1, -1],
	"palm": ["TilesetDesert", 10, 10, 2, 2, 1, -1], "palm2": ["TilesetDesert", 12, 10, 2, 2, 1, -1], "palms": ["TilesetDesert", 10, 7, 4, 3, 2, -1],
	"house_o": ["TilesetHouse", 0, 0, 4, 3, 2, 1], "house_t": ["TilesetHouse", 4, 0, 4, 3, 2, 1], "house_y": ["TilesetHouse", 8, 0, 4, 3, 2, 1], "house_r": ["TilesetHouse", 12, 0, 4, 3, 2, 1], "inn": ["TilesetHouse", 16, 0, 3, 3, 2, 1], "smithy": ["TilesetHouse", 19, 0, 4, 3, 2, 2], "kiln": ["TilesetHouse", 23, 0, 3, 3, 2, 1], "house_w": ["TilesetHouse", 26, 0, 3, 3, 2, 1],
	"bigroof": ["TilesetHouse", 25, 7, 4, 7, 4, 1], "torii": ["TilesetHouse", 0, 5, 3, 2, -1, -1], "igloo": ["TilesetHouse", 0, 11, 3, 3, 2, 1], "igloo2": ["TilesetHouse", 6, 11, 3, 3, 2, 1], "tent": ["TilesetHouse", 0, 7, 3, 3, 2, 1], "hut": ["TilesetHouse", 3, 7, 3, 3, 2, 1],
	"arch": ["TilesetHouse", 29, 20, 3, 3, -2, -1], "bear_t": ["TilesetHouse", 1, 15, 2, 3, 2, -1], "bear_g": ["TilesetHouse", 1, 19, 2, 3, 2, -1], "buddha_t": ["TilesetHouse", 3, 15, 2, 2, 1, -1], "buddha_g": ["TilesetHouse", 5, 19, 2, 2, 1, -1], "frog_g": ["TilesetHouse", 3, 21, 2, 2, 1, -1], "racoon_t": ["TilesetHouse", 5, 17, 2, 2, 1, -1], "racoon_g": ["TilesetHouse", 5, 21, 2, 2, 1, -1],
	"pillar_t": ["TilesetHouse", 0, 15, 1, 3, 1, -1], "pillar_g": ["TilesetHouse", 0, 19, 1, 3, 1, -1], "stall": ["TilesetHouse", 16, 16, 3, 2, 1, -1], "stall2": ["TilesetHouse", 19, 16, 3, 2, 1, -1], "weapons": ["TilesetHouse", 14, 11, 2, 2, 1, -1], "weapons2": ["TilesetHouse", 14, 13, 2, 2, 1, -1],
	"veg": ["TilesetHouse", 19, 14, 2, 2, 2, -1], "barrels": ["TilesetHouse", 16, 13, 3, 1, 1, -1], "banner": ["TilesetHouse", 23, 20, 1, 2, 1, -1], "banner2": ["TilesetHouse", 27, 20, 1, 2, 1, -1], "stove": ["TilesetHouse", 31, 13, 2, 2, 1, -1], "stove_g": ["TilesetHouse", 29, 13, 2, 2, 1, -1], "carcass": ["TilesetHouse", 29, 8, 2, 2, 1, -1],
	"d_dome": ["TilesetDesert", 0, 0, 3, 3, 2, 1], "d_tower": ["TilesetDesert", 3, 0, 3, 5, 3, 1], "d_house": ["TilesetDesert", 6, 0, 4, 3, 2, 1], "d_big": ["TilesetDesert", 16, 0, 4, 4, 3, 1], "d_house2": ["TilesetDesert", 6, 3, 4, 4, 3, 1], "d_face": ["TilesetDesert", 0, 6, 2, 3, 2, -1], "d_lion": ["TilesetDesert", 0, 9, 2, 3, 2, -1], "d_stall": ["TilesetDesert", 2, 10, 2, 2, 1, -1], "d_stall2": ["TilesetDesert", 4, 10, 2, 2, 1, -1], "d_pool": ["TilesetDesert", 8, 7, 2, 2, 2, -1], "d_well": ["TilesetDesert", 0, 3, 2, 2, 1, -1],
	"a_house": ["TilesetVillageAbandoned", 0, 0, 4, 3, 2, 1], "a_hut": ["TilesetVillageAbandoned", 11, 0, 3, 3, 2, 1], "a_hut2": ["TilesetVillageAbandoned", 11, 3, 3, 3, 2, 1], "a_big": ["TilesetVillageAbandoned", 12, 6, 4, 5, 3, 1], "a_buddha": ["TilesetVillageAbandoned", 0, 3, 2, 2, 1, -1], "a_frog": ["TilesetVillageAbandoned", 9, 5, 2, 2, 1, -1], "a_wall": ["TilesetVillageAbandoned", 8, 0, 3, 3, 2, -1], "a_tree": ["TilesetVillageAbandoned", 0, 6, 4, 3, 2, -1], "a_tree2": ["TilesetVillageAbandoned", 4, 6, 2, 2, 2, -1], "a_cart": ["TilesetVillageAbandoned", 9, 7, 2, 2, 1, -1],
	"cave_g": ["TilesetReliefDetail", 0, 7, 3, 3, 2, 1], "cave_b": ["TilesetReliefDetail", 3, 7, 3, 3, 2, 1], "temple_door": ["TilesetTemple", 8, 6, 3, 3, 2, 1], "temple_throne": ["TilesetTemple", 1, 12, 2, 3, 2, -1], "temple_pool": ["TilesetTemple", 11, 12, 3, 3, 3, -1],
	"flame_tower": ["TilesetTowers", 12, 0, 2, 2, 1, -1], "flame_dead": ["TilesetTowers", 16, 0, 2, 2, 1, -1],
	"shelf": ["TilesetElement", 8, 7, 2, 2, 1, -1], "shelf2": ["TilesetElement", 10, 7, 2, 2, 1, -1], "drawer": ["TilesetElement", 6, 7, 2, 2, 1, -1], "plant": ["TilesetElement", 0, 7, 1, 2, 1, -1], "table": ["TilesetElement", 2, 10, 3, 1, 1, -1], "cabinet": ["TilesetElement", 1, 7, 1, 2, 1, -1], "sign": ["TilesetElement", 11, 1, 3, 1, 1, -1], "cart": ["TilesetElement", 0, 3, 2, 2, 1, -1], "cart2": ["TilesetElement", 2, 3, 2, 2, 1, -1], "stone": ["TilesetElement", 0, 5, 1, 2, 1, -1], "laundry": ["TilesetElement", 14, 2, 2, 2, 1, -1], "pot": ["TilesetElement", 2, 9, 1, 1, 1, -1], "scare": ["TilesetElement", 15, 0, 1, 1, 1, -1],
	"bed_r": ["tileset_bed", 0, 3, 2, 3, 3, -1], "bed_b": ["tileset_bed", 7, 3, 2, 3, 3, -1], "bed_y": ["tileset_bed", 0, 0, 2, 3, 3, -1], "bed_g": ["tileset_bed", 7, 0, 2, 3, 3, -1],
	"campfire": ["tileset_camp", 12, 3, 2, 2, 2, -1], "logs": ["tileset_camp", 1, 5, 2, 2, 1, -1], "barrel": ["tileset_camp", 4, 6, 2, 2, 1, -1], "crates": ["tileset_camp", 4, 5, 2, 1, 1, -1], "camp": ["tileset_camp", 4, 0, 3, 3, 2, 1], "campstove": ["tileset_camp", 8, 3, 2, 2, 1, -1],
}

# 바닥 장식: [시트, x, y]
const THEMES := {
	"forest": {"base": [[0, 12], [1, 12], [2, 12], [3, 12], [4, 12]], "dirt": [0, 7], "water": [0, 6], "big": ["big_g", "big_g", "big_p"], "trees": ["tree_g", "tree_g", "tree_p", "tree_o"], "single": [[0, 10], [1, 10], [3, 10], [9, 10], [2, 10]], "decor": [[0, 2, 0], [3, 2, 0], [4, 2, 0], [5, 2, 0], [2, 0, 0], [2, 11, 1]], "bg": "forest"},
	"deep": {"base": [[11, 12], [12, 12], [13, 12], [14, 12], [15, 12]], "dirt": [11, 7], "water": [0, 6], "big": ["big_p", "big_p", "big_g"], "trees": ["tree_p", "tree_p", "tree_g"], "single": [[4, 11], [5, 11], [3, 10], [17, 9]], "decor": [[2, 2, 0], [1, 2, 0], [5, 2, 0], [4, 11, 1]], "bg": "deep"},
	"desert": {"base": [[0, 5], [0, 5], [0, 5], [1, 5], [3, 5]], "dirt": [0, 0], "water": [0, 0], "big": ["rock_b", "rock_b2", "rock_t"], "trees": ["rock_b", "rock_b2", "palm", "palm2", "rock_b"], "single": [[15, 9], [17, 13], [18, 13], [19, 13]], "decor": [[5, 0, 0], [8, 0, 0], [13, 0, 0], [14, 0, 0], [4, 0, 0]], "bg": "desert"},
	"snow": {"base": [[0, 19], [0, 19], [0, 19], [1, 19], [3, 19]], "dirt": [0, 14], "water": [13, 0], "big": ["big_s2", "big_s1", "big_w"], "trees": ["tree_s2", "tree_s1", "tree_w", "snowrock"], "single": [[5, 12], [4, 12], [10, 13], [10, 12]], "decor": [[0, 3, 0], [2, 3, 0], [3, 3, 0], [4, 3, 0], [10, 0, 0]], "bg": "snow"},
	"ash": {"base": [[11, 19], [11, 19], [12, 19], [13, 19], [14, 19]], "dirt": [11, 14], "water": [13, 6], "lava": true, "big": ["big_dead", "rock_tg", "rock_g2"], "trees": ["rock_g", "rock_g2", "tree_dead"], "single": [[18, 9], [17, 17], [18, 17], [4, 14]], "decor": [[0, 1, 0], [5, 0, 0], [13, 0, 0], [15, 0, 0]], "bg": "ash"},
	"fog": {"base": [[11, 19], [12, 19], [13, 19], [14, 19], [15, 19]], "dirt": [11, 14], "water": [13, 6], "big": ["a_tree", "big_dead"], "trees": ["tree_dead", "a_tree2", "tree_dead"], "single": [[2, 10], [4, 9], [18, 9]], "decor": [[2, 2, 0], [0, 2, 0], [6, 0, 0], [14, 0, 0]], "bg": "fog"},
	"dream": {"base": [[11, 5], [12, 5], [13, 5], [14, 5], [11, 5]], "dirt": [11, 0], "water": [0, 6], "big": ["big_pink"], "trees": ["tree_pink", "tree_pink", "tree_w"], "single": [[0, 10], [6, 11]], "decor": [[2, 0, 0], [3, 0, 0], [5, 2, 0]], "bg": "dream"},
	# 실내/던전: floor = InteriorFloor 블록, wall = WallSimple 블록
	"house": {"floor": [0, 6], "wall": [5, 0], "bg": "ruins", "water": [0, 0]},
	"shrine": {"floor": [11, 6], "wall": [5, 6], "bg": "shrine", "water": [0, 0]},
	"den": {"floor": [11, 12], "wall": [0, 6], "bg": "den", "water": [13, 6]},
	"ruins": {"floor": [0, 12], "wall": [0, 0], "bg": "ruins", "water": [0, 0]},
	"icecave": {"floor": [11, 6], "wall": [5, 6], "tint": [Color("2b4a66"), Color("dff2fa")], "bg": "snow", "water": [13, 0], "ice": true},
	"lava": {"floor": [11, 12], "wall": [0, 6], "bg": "ash", "water": [13, 6], "lava": true},
	"tower": {"floor": [11, 6], "wall": [0, 6], "bg": "tower", "water": [13, 6]},
}

var w := 0
var h := 0
var theme := {}
var def := {}
var solid := PackedByteArray()
var wall := PackedByteArray()
var dirt := PackedByteArray()
var water := PackedByteArray()
var ice := PackedByteArray()
var taken := PackedByteArray()
var props := []      # {name, x, y} 또는 {tile:[sheet,x,y], x, y}
var marks := {}      # 글자 -> [Vector2i] (타일 좌표)
var ground: Image
var overlay: Image   # 던전 벽 윗부분 (사용 안 하면 null)
var rng := RandomNumberGenerator.new()
static var _imgs := {}

## 물가 타일에 붙은 땅 색을 투명하게 지워, 어떤 바닥 위에서도 네모난 테두리가 남지 않게 한다.
const LAND := ["ffcb8d", "ffad5d", "d78b4a", "f2eaf1", "d2c9c9", "adbc3a", "a8a129", "b3957f", "8e7c73"]
static func water_img() -> Image:
	if not _imgs.has("water_clear"):
		var im := img("TilesetWater").duplicate() as Image
		for y in range(0, 176):
			for x in range(0, 384):
				if im.get_pixel(x, y).to_html(false) in LAND: im.set_pixel(x, y, Color(0, 0, 0, 0))
		_imgs["water_clear"] = im
	return _imgs["water_clear"]

## 밝기만 남기고 두 색 사이로 다시 칠한 타일 (얼음 동굴)
func tinted(sheet: String) -> Image:
	if not theme.has("tint") or not sheet.begins_with("Interior/"): return img(sheet)
	var key := "tint_" + sheet
	if not _imgs.has(key):
		var im := img(sheet).duplicate() as Image
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				if c.a > 0.5 and c.v > 0.16:
					im.set_pixel(x, y, (theme.tint[0] as Color).lerp(theme.tint[1], clampf(c.get_luminance() * 1.35, 0.0, 1.0)))
		_imgs[key] = im
	return _imgs[key]

static func img(sheet: String) -> Image:
	if not _imgs.has(sheet):
		var im: Image = DB.tex(T + sheet).get_image()
		im.convert(Image.FORMAT_RGBA8)
		_imgs[sheet] = im
	return _imgs[sheet]

func ix(x: int, y: int) -> int: return y * w + x
func inside(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < w and y < h
func is_solid(x: int, y: int) -> bool: return not inside(x, y) or solid[ix(x, y)] != 0

func build(id: String, d: Dictionary) -> void:
	def = d
	theme = THEMES[d.theme]
	rng.seed = hash(id)
	var rows: Array = d.rows
	var cw := 0
	for r in rows: cw = maxi(cw, r.length())
	w = cw * 2
	h = rows.size() * 2
	for a in [solid, wall, dirt, water, ice, taken]: a.resize(w * h)
	solid.fill(0); wall.fill(0); dirt.fill(0); water.fill(0); ice.fill(0); taken.fill(0)
	var dungeon: bool = theme.has("floor")
	for cy in rows.size():
		for cx in cw:
			var ch: String = rows[cy][cx] if cx < rows[cy].length() else "#"
			var kind := ch
			if not ch in "#.=~_ ":
				if not marks.has(ch): marks[ch] = []
				marks[ch].append(Vector2i(cx * 2, cy * 2))
				kind = "."
				for o in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
					var ny: int = cy + o[1]
					var nx: int = cx + o[0]
					if ny >= 0 and ny < rows.size() and nx >= 0 and nx < rows[ny].length():
						if rows[ny][nx] == "=": kind = "="; break
						if rows[ny][nx] == "_" and ch in d.get("on_ice", ""): kind = "_"; break
			for q in 4:
				var i := ix(cx * 2 + q % 2, cy * 2 + q / 2)
				if kind == "#" or kind == " ": wall[i] = 1
				elif kind == "=": dirt[i] = 1
				elif kind == "~": water[i] = 1
				elif kind == "_": ice[i] = 1
	if not dungeon: _roughen()
	for i in w * h: solid[i] = 1 if wall[i] or water[i] else 0
	# 소품 배치
	var pd: Dictionary = d.get("props", {})
	for k in pd:
		for m in marks.get(k, []): add_prop(pd[k], m.x, m.y)
	if not dungeon: _plant()
	_bake(dungeon)

## 숲 가장자리를 자연스럽게 흐트러뜨린다 (열린 칸은 막지 않는다).
func _roughen() -> void:
	var open := []
	for y in range(2, h - 2):
		for x in range(2, w - 2):
			if wall[ix(x, y)] == 1:
				var n := 0
				for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					var j := ix(x + o[0], y + o[1])
					if wall[j] == 0 and water[j] == 0: n += 1
				if n >= 1 and rng.randf() < 0.28: open.append(ix(x, y))
	for i in open: wall[i] = 0

func add_prop(name: String, x: int, y: int) -> void:
	var p: Array = PROPS[name]
	props.append({"name": name, "x": x, "y": y})
	for yy in p[4]:
		for xx in p[3]:
			if not inside(x + xx, y + yy): continue
			var i := ix(x + xx, y + yy)
			taken[i] = 1
			var s := false
			if p[5] == -1: s = yy == p[4] - 1 and xx != 1          # 토리이: 가운데 통과
			elif p[5] == -2: s = yy == 2 and xx != 1
			else: s = yy >= p[4] - p[5] and not (p[6] == xx and yy == p[4] - 1)
			if s: solid[i] = 1

func _fits(x: int, y: int, ww: int, hh: int) -> bool:
	for yy in hh:
		for xx in ww:
			if inside(x + xx, y + yy):
				if wall[ix(x + xx, y + yy)] == 0 or taken[ix(x + xx, y + yy)] == 1: return false
	return true

func _plant() -> void:
	for y in range(-1, h):
		for x in range(-1, w):
			if inside(x, y) and (wall[ix(x, y)] == 0 or taken[ix(x, y)] == 1): continue
			if not _fits(x, y, 1, 1): continue
			var name := ""
			var r := rng.randf()
			if r < 0.35:
				var b: String = theme.big[rng.randi() % theme.big.size()]
				var p: Array = PROPS[b]
				# 큰 나무의 맨 윗줄은 그림이 겹쳐도 되므로 아래 줄만 검사
				if _fits(x, y, p[3], p[5]) and y + p[5] <= h + 1: name = b
			if name == "" and r < 0.93 and _fits(x, y, 2, 2): name = theme.trees[rng.randi() % theme.trees.size()]
			if name != "":
				var p: Array = PROPS[name]
				var top: int = p[4] - p[5]
				props.append({"name": name, "x": x, "y": y - top})
				for yy in p[5]:
					for xx in p[3]:
						if inside(x + xx, y + yy): taken[ix(x + xx, y + yy)] = 1
			elif inside(x, y):
				var s: Array = theme.single[rng.randi() % theme.single.size()]
				props.append({"tile": ["TilesetNature", s[0], s[1]], "x": x, "y": y})
				taken[ix(x, y)] = 1

func _mask(a: PackedByteArray, x: int, y: int) -> int:
	var m := 0
	var bits := [[0, -1, 1], [1, -1, 2], [1, 0, 4], [1, 1, 8], [0, 1, 16], [-1, 1, 32], [-1, 0, 64], [-1, -1, 128]]
	for b in bits:
		var nx: int = clampi(x + b[0], 0, w - 1)
		var ny: int = clampi(y + b[1], 0, h - 1)
		if a[ix(nx, ny)] == 1: m |= b[2]
	for c in [[2, 1, 4], [8, 4, 16], [32, 16, 64], [128, 64, 1]]:
		if not (m & c[1] and m & c[2]): m &= ~c[0]
	return m

func _blob(sheet: String, org: Array, a: PackedByteArray) -> void:
	var src := water_img() if sheet == "TilesetWater" else tinted(sheet)
	for y in h:
		for x in w:
			if a[ix(x, y)] == 0: continue
			var t: Vector2i = BLOB[_mask(a, x, y)]
			ground.blend_rect(src, Rect2i((org[0] + t.x) * TS, (org[1] + t.y) * TS, TS, TS), Vector2i(x * TS, y * TS))

func _bake(dungeon: bool) -> void:
	ground = Image.create_empty(w * TS, h * TS, false, Image.FORMAT_RGBA8)
	if dungeon:
		ground.fill(Color("141b1b"))
		var fl := PackedByteArray()
		fl.resize(w * h)
		for i in w * h: fl[i] = 0 if wall[i] else 1
		# 벽 타일의 투명한 부분 아래에 바닥이 보이도록 먼저 바닥 중앙 타일을 깐다
		var src := tinted("Interior/TilesetInteriorFloor")
		var c := Rect2i((theme.floor[0] + 1) * TS, (theme.floor[1] + 1) * TS, TS, TS)
		for y in h:
			for x in w:
				if wall[ix(x, y)] and _near_floor(x, y): ground.blit_rect(src, c, Vector2i(x * TS, y * TS))
		_blob("Interior/TilesetInteriorFloor", theme.floor, fl)
		if water.has(1): _pools()
		if ice.has(1): _blob("TilesetWater", [13, 0], ice)
		_walls()
	else:
		var src := img("TilesetFloor")
		for y in h:
			for x in w:
				var b: Array = theme.base[0] if rng.randf() < 0.72 else theme.base[rng.randi() % theme.base.size()]
				ground.blit_rect(src, Rect2i(b[0] * TS, b[1] * TS, TS, TS), Vector2i(x * TS, y * TS))
		_blob("TilesetFloor", theme.dirt, dirt)
		if water.has(1): _pools()
		if ice.has(1): _blob("TilesetWater", [13, 0], ice)
		for y in h:
			for x in w:
				var i := ix(x, y)
				if wall[i] or water[i] or ice[i] or taken[i] or dirt[i]: continue
				if rng.randf() < 0.09:
					var d: Array = theme.decor[rng.randi() % theme.decor.size()]
					ground.blend_rect(img("TilesetFloorDetail" if d[2] == 0 else "TilesetNature"), Rect2i(d[0] * TS, d[1] * TS, TS, TS), Vector2i(x * TS, y * TS))

func _pools() -> void:
	if not theme.get("lava", false):
		_blob("TilesetWater", theme.water, water)
		return
	# 보라 늪 타일을 용암색으로 변환해 사용
	var key := "lava_water"
	if not _imgs.has(key):
		var im := water_img().duplicate() as Image
		for y in range(96, 176):
			for x in range(208, 384):
				var c := im.get_pixel(x, y)
				if c.a > 0.5 and c.b > c.g + 0.08 and c.r > 0.45 and c.r < 0.9: im.set_pixel(x, y, Color(1.0, 0.45, 0.16) if c.v > 0.68 else Color(0.85, 0.24, 0.12))
				elif c.a > 0.5 and c.v > 0.92 and c.s < 0.15: im.set_pixel(x, y, Color(1.0, 0.85, 0.4))
		_imgs[key] = im
	var src: Image = _imgs[key]
	for y in h:
		for x in w:
			if water[ix(x, y)] == 0: continue
			var t: Vector2i = BLOB[_mask(water, x, y)]
			ground.blend_rect(src, Rect2i((13 + t.x) * TS, (6 + t.y) * TS, TS, TS), Vector2i(x * TS, y * TS))

func _w(x: int, y: int) -> bool: return not inside(x, y) or wall[ix(x, y)] == 1
func _near_floor(x: int, y: int) -> bool:
	for yy in range(-1, 2):
		for xx in range(-1, 2):
			if not _w(x + xx, y + yy): return true
	return false

func _walls() -> void:
	var src := tinted("Interior/TilesetWallSimple")
	var o := Vector2i(theme.wall[0], theme.wall[1])
	for y in h:
		for x in w:
			if not wall[ix(x, y)]: continue
			var n := not _w(x, y - 1)
			var s := not _w(x, y + 1)
			var e := not _w(x + 1, y)
			var l := not _w(x - 1, y)
			var t := Vector2i(-1, -1)
			if n and l: t = Vector2i(2, 1)
			elif n and e: t = Vector2i(3, 1)
			elif s and l: t = Vector2i(2, 2)
			elif s and e: t = Vector2i(3, 2)
			elif s: t = Vector2i(1, 0)
			elif n: t = Vector2i(1, 4)
			elif e: t = Vector2i(0, 1)
			elif l: t = Vector2i(4, 1)
			elif not _w(x + 1, y + 1): t = Vector2i(0, 0)
			elif not _w(x - 1, y + 1): t = Vector2i(4, 0)
			elif not _w(x + 1, y - 1): t = Vector2i(0, 4)
			elif not _w(x - 1, y - 1): t = Vector2i(4, 4)
			if t.x >= 0: ground.blend_rect(src, Rect2i((o.x + t.x) * TS, (o.y + t.y) * TS, TS, TS), Vector2i(x * TS, y * TS))
