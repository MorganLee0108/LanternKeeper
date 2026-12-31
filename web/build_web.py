"""등불지기 웹판(휴대폰용) 만들기.   실행: python web\\build_web.py

원본 assets 는 읽기만 한다. %TEMP%\\lk_webbuild\\proj 에 복사한 뒤 그 복사본에서만
  - 음악: 게임이 부르는 곡만 남기고 낮은 비트레이트 ogg 로 다시 인코딩 (길이 검사)
  - 효과음: 게임이 부르는 것만 남김 (원본 .import 가 이미 QOA 압축, 반복 없음)
  - 글꼴: 게임이 쓰는 글자만 남김 (빠진 글자가 있으면 실패)
을 하고 웹으로 내보내 dist\\web 에 넣는다. 변환 결과와 .godot 는 다음 실행 때 재사용한다.
필요한 것: Godot 4.8 + 웹 템플릿, ffmpeg/ffprobe, fonttools
"""
import os, re, shutil, struct, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORK = Path(tempfile.gettempdir()) / "lk_webbuild"
PROJ, CACHE, OUT = WORK / "proj", WORK / "cache", WORK / "out"
DIST = ROOT / "dist" / "web"
GODOT = os.environ.get("GODOT", r"C:\Users\GMLEE\Tools\godot\Godot_v4.8-stable_win64_console.exe")
SKIP = {".git", ".godot", ".claude", "dist", "docs", "tests", "licenses"}
OGG_Q = "1"             # libvorbis 품질 1 = 스테레오 약 80kbps
MAX_DRIFT = 0.005       # 음악 길이 차이 허용(초)
T0 = time.time()


def say(*a): print(f"[{time.time() - T0:5.1f}s]", *a, flush=True)
def die(msg): sys.exit("실패: " + msg)


def run(cmd, **kw):
    return subprocess.run([str(c) for c in cmd], stdin=subprocess.DEVNULL, capture_output=True, text=True,
                          encoding="utf-8", errors="replace", **kw)


def put(src: Path, dst: Path):
    """크기나 시각이 다를 때만 복사."""
    s = src.stat()
    if dst.exists():
        d = dst.stat()
        if d.st_size == s.st_size and abs(d.st_mtime - s.st_mtime) < 0.01: return
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)


def cached(src: Path, tag: str) -> Path:
    s = src.stat()
    return CACHE / f"{src.stem}.{s.st_size}_{s.st_mtime_ns}.{tag}{src.suffix}"


def duration(p: Path) -> float:
    r = run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=duration", "-of", "csv=p=0", p])
    return float(r.stdout.strip().strip(","))


def make_ogg(src: Path) -> Path:
    dst = cached(src, "q" + OGG_Q)
    if not dst.exists():
        tmp = dst.with_suffix(".tmp.ogg")
        r = run(["ffmpeg", "-y", "-v", "error", "-i", src, "-map", "0:a:0", "-c:a", "libvorbis", "-q:a", OGG_Q, tmp])
        if r.returncode: die(f"ffmpeg {src.name}: {r.stderr}")
        a, b = duration(src), duration(tmp)
        if abs(a - b) > MAX_DRIFT: die(f"길이가 달라짐 {src.name}: {a:.4f} -> {b:.4f}")
        tmp.replace(dst)
    return dst if dst.stat().st_size < src.stat().st_size else src


def make_ttf(src: Path, chars: set, tag: str) -> Path:
    from fontTools import subset
    from fontTools.ttLib import TTFont
    dst = cached(src, tag)
    full = set(TTFont(src, lazy=True).getBestCmap())
    if not dst.exists():
        o = subset.Options()
        o.name_IDs = o.name_languages = ["*"]     # 이름, 저작권, OFL 정보 유지
        o.name_legacy = o.notdef_outline = True
        o.layout_features = ["*"]
        f = subset.load_font(str(src), o)
        s = subset.Subsetter(o)
        s.populate(unicodes=chars & full)
        s.subset(f)
        tmp = dst.with_suffix(".tmp")
        subset.save_font(f, str(tmp), o)
        tmp.replace(dst)
    a, b = TTFont(src), TTFont(dst)
    lost = (chars & full) - set(b.getBestCmap())
    if lost: die(f"{src.name} 에서 글자가 빠짐: " + "".join(map(chr, sorted(lost)[:50])))
    names = lambda f: {(n.nameID, n.platformID, n.langID): n.string for n in f["name"].names}
    if names(a) != names(b): die(f"{src.name} 의 이름/라이선스 정보가 달라짐")
    return dst


def read_pck(p: Path) -> dict:
    """pck 안의 파일 이름 -> 크기."""
    with open(p, "rb") as f:
        magic, ver = struct.unpack("<4sI", f.read(8))
        if magic != b"GDPC" or ver not in (2, 3, 4): die(f"모르는 pck 형식 {magic} {ver}")
        f.read(12)
        f.read(12)                                      # flags, file_base
        if ver >= 3: f.seek(struct.unpack("<Q", f.read(8))[0])
        else: f.read(64)
        out = {}
        for _ in range(struct.unpack("<I", f.read(4))[0]):
            n = struct.unpack("<I", f.read(4))[0]
            name = f.read(n).rstrip(b"\0").decode("utf-8").removeprefix("res://")
            _, size = struct.unpack("<QQ", f.read(16))
            f.read(20)
            out[name] = size
        return out


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    for d in (PROJ, CACHE): d.mkdir(parents=True, exist_ok=True)
    if OUT.exists(): shutil.rmtree(OUT)
    OUT.mkdir()

    files = {}      # 복사본에서의 상대 경로 -> 가져올 파일
    for top in ROOT.iterdir():
        if top.name in SKIP: continue
        for p in ([top] if top.is_file() else top.rglob("*")):
            if p.is_file() and "__pycache__" not in p.parts: files[p.relative_to(ROOT).as_posix()] = p

    # 게임이 부르는 소리만 남긴다: 코드에 "곡이름" 이나 "폴더/이름" 이 따옴표째 있는 것
    code = "\n".join(p.read_text(encoding="utf-8") for r, p in files.items() if r.endswith((".gd", ".tscn", ".tres", ".godot")))
    quoted = set(re.findall(r'"([^"\n]*)"', code))
    def used(rel):
        q = Path(rel).with_suffix("").as_posix()
        parts = q.split("/")
        return any("/".join(parts[i:]) in quoted for i in range(len(parts))) or f"res://{rel}" in quoted
    sounds = [r for r in files if r.endswith((".ogg", ".wav"))]
    drop = [r for r in sounds if not used(r)]
    for r in drop:
        files.pop(r)
        files.pop(r + ".import", None)
    keep = [r for r in sounds if r in files]
    snd = files["scripts/snd.gd"].read_text(encoding="utf-8")
    for const, pat in (("M", "assets/Audio/Musics/%s.ogg"), ("S", "assets/Audio/Sounds/%s.wav"), ("J", "assets/Audio/Jingles/%s.wav")):
        m = re.search(r"const %s := \{(.*?)\}" % const, snd, re.S)
        if not m: die(f"snd.gd 에서 표 {const} 를 못 찾음")
        for v in re.findall(r':\s*"([^"]+)"', m[1]):
            if pat % v not in keep: die(f"snd.gd 가 부르는 소리가 없음: {pat % v}")
    say(f"소리 {len(keep)}개 사용, 안 쓰는 {len(drop)}개 제외")

    # 글자: 코드의 모든 글자 + ASCII + KS X 1001 전체(한글 2350자, 화살표, 도형, 자모) + 자모/기호 구역
    chars = {ord(c) for c in code if ord(c) >= 32} | set(range(0x20, 0x7F)) | set(range(0xA0, 0x100))
    for a in list(range(0xA1, 0xAD)) + list(range(0xB0, 0xC9)):
        for b in range(0xA1, 0xFF):
            try: chars.add(ord(bytes((a, b)).decode("euc-kr")))
            except UnicodeDecodeError: pass
    for lo, hi in ((0x2010, 0x2040), (0x2190, 0x2200), (0x2460, 0x2500), (0x2500, 0x2700), (0x3000, 0x3040), (0x3130, 0x3190)):
        chars |= set(range(lo, hi))
    if sum(0xAC00 <= c <= 0xD7A3 for c in chars) < 2350: die("한글 2350자가 다 들어오지 않음")
    tag = "c%08x" % (__import__("zlib").crc32(repr(sorted(chars)).encode()))

    with ThreadPoolExecutor(max_workers=os.cpu_count()) as ex:
        oggs = [r for r in keep if r.endswith(".ogg")]
        for r, p in zip(oggs, ex.map(lambda r: make_ogg(files[r]), oggs)): files[r] = p
    say("음악 변환 끝 (길이 확인됨)")
    for r in [r for r in files if r.endswith(".ttf")]: files[r] = make_ttf(files[r], chars, tag)
    say("글꼴 줄이기 끝 (빠진 글자 없음)")

    for p in list(PROJ.rglob("*")):
        rel = p.relative_to(PROJ)
        if p.is_file() and rel.parts[0] != ".godot" and rel.as_posix() not in files and p.suffix != ".uid": p.unlink()
    for r, p in files.items():
        # 가져오기 때 고도가 복사본의 .import 를 다시 쓰므로, 내용이 바뀐 게 아니면 그대로 둔다
        put(p, PROJ / r)

    base = [GODOT, "--headless", "--audio-driver", "Dummy", "--path", PROJ]
    r = run(base + ["--import"], timeout=400)
    if r.returncode: die("가져오기\n" + (r.stdout + r.stderr)[-3000:])
    say("가져오기 끝")
    r = run(base + ["--export-release", "Web", OUT / "index.html"], timeout=400)
    log = r.stdout + r.stderr
    errs = [l for l in log.splitlines() if "ERROR" in l]
    if r.returncode or not (OUT / "index.pck").exists(): die("내보내기\n" + log[-3000:])
    for l in errs[:10]: print("   ", l)
    say("내보내기 끝")

    pck = read_pck(OUT / "index.pck")
    for r in keep + [r for r in files if r.endswith(".ttf")]:
        if r + ".import" not in pck: die(f"pck 에 없음: {r}")
    kinds = {}
    for n, s in pck.items():
        k = Path(n).suffix
        kinds[k] = kinds.get(k, 0) + s
    for k, s in sorted(kinds.items(), key=lambda x: -x[1])[:8]: print(f"    {k:14} {s / 1e6:7.2f} MB")

    old = (DIST / "index.pck").stat().st_size if (DIST / "index.pck").exists() else 0
    DIST.mkdir(parents=True, exist_ok=True)
    for p in OUT.iterdir(): shutil.copy2(p, DIST / p.name)
    shutil.copytree(ROOT / "licenses", DIST / "licenses", dirs_exist_ok=True)
    (DIST / ".nojekyll").touch()
    say(f"완료: pck {old / 1e6:.1f} -> {(DIST / 'index.pck').stat().st_size / 1e6:.1f} MB, wasm {(DIST / 'index.wasm').stat().st_size / 1e6:.1f} MB  ({DIST})")


if __name__ == "__main__":
    main()
