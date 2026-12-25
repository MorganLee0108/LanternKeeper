extends SceneTree
## release.ps1 이 부른다: 원본을 읽기만 해서 배포용 엔진이 읽을 묶음(.pck)을 만든다.
## 사용: godot --headless --path <빈 프로젝트> --script pack.gd -- <원본 폴더> <고친 파일 폴더> <만들 .pck>
var pk := PCKPacker.new()
var n := 0
var bad := 0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if pk.pck_start(a[2]) != OK:
		print("PACK FAIL")
		quit(1)
		return
	for d in ["assets", "scripts", "tests", ".godot/imported"]: add(a[0], a[1], d)
	for f in ["project.godot", "main.tscn", "icon.png", "icon.png.import", ".godot/global_script_class_cache.cfg", ".godot/uid_cache.bin"]: one(a[0], a[1], f)
	if pk.flush() != OK: bad += 1
	print("PACK files ", n, " bad ", bad)
	quit(1 if bad else 0)

func add(root: String, fixed: String, d: String) -> void:
	for f in DirAccess.get_files_at(root.path_join(d)): if f.get_extension() != "md5": one(root, fixed, d.path_join(f))
	for x in DirAccess.get_directories_at(root.path_join(d)): if d != "tests": add(root, fixed, d.path_join(x))

func one(root: String, fixed: String, f: String) -> void:
	var src := fixed.path_join(f)      # 고친 파일이 있으면 그쪽을 쓴다
	if not FileAccess.file_exists(src): src = root.path_join(f)
	n += 1
	if pk.add_file("res://" + f, src) != OK: bad += 1