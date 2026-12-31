# -*- coding: utf-8 -*-
"""휴대폰을 흉내 낸 크롬으로 dist/web 의 터치 조작을 시험한다.

  python tests\\web_touch.py                    전부 (배치, 놀기, 회전, 전투)
  python tests\\web_touch.py --only 배치,회전    일부만
  python tests\\web_touch.py --out <폴더> --save <save0.json> --web <폴더>

별도 임시 프로필의 보이지 않는 크롬을 쓴다. 평소 크롬과 실제 저장은 건드리지 않고, 소리도 나지 않는다.
필요한 것: Chrome, pip install websocket-client pillow numpy
"""
import argparse, base64, functools, http.server, io, json, os, queue, shutil, socket, subprocess, sys, tempfile, threading, time, traceback, urllib.request

import numpy as np
import websocket
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRATCH = r"C:\Users\GMLEE\AppData\Local\Temp\claude\s\756235778433\scratchpad"
CHROME = [r"C:\Program Files\Google\Chrome\Application\chrome.exe", r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
          os.path.expandvars(r"%LOCALAPPDATA%\Google\Chrome\Application\chrome.exe")]
UA = "Mozilla/5.0 (Linux; Android 14; SM-S921N) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Mobile Safari/537.36"
DEVICES = [("세로360", 360, 740, 3), ("세로390", 390, 844, 3), ("가로844", 844, 390, 3), ("가로667", 667, 375, 2), ("태블릿820", 820, 1180, 2)]
BTN = ["stick", "bZ", "bX", "bE", "bF"]
SECTIONS = ["배치", "놀기", "회전", "전투"]

LOCK = threading.Lock()
FAILS, PASSES = [], []


def say(*a):
    with LOCK:
        print(*a, flush=True)


def check(sec, name, ok, why=""):
    (PASSES if ok else FAILS).append(f"{sec}: {name}")
    say(("통과" if ok else "실패"), f"[{sec}]", name, ("" if ok and not why else f"- {why}" if why else ""))
    return ok


# ---------------------------------------------------------------- 서버와 크롬
class Quiet(http.server.SimpleHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm", ".js": "text/javascript", ".pck": "application/octet-stream"}

    def log_message(self, *a): pass

    def handle(self):
        try: super().handle()
        except (ConnectionError, OSError): pass      # 탭을 닫으면 내려받기가 끊긴다


class Server(http.server.ThreadingHTTPServer):
    daemon_threads = True

    def handle_error(self, *a): pass


def free_port():
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    p = s.getsockname()[1]
    s.close()
    return p


class Chrome:
    def __init__(self, gl):
        exe = next((p for p in CHROME if os.path.exists(p)), None)
        if not exe: raise SystemExit("Chrome 을 찾지 못했습니다")
        self.dir = tempfile.mkdtemp(prefix="lk_touch_")
        self.port = free_port()
        # 관리자 창에서 띄우면 크롬이 스스로 권한을 낮춰 다시 뜨면서 연결이 끊긴다 → --do-not-de-elevate
        args = [exe, "--headless=new", "--mute-audio", "--do-not-de-elevate", f"--remote-debugging-port={self.port}", "--remote-debugging-address=127.0.0.1", "--remote-allow-origins=*",
                f"--user-data-dir={self.dir}", "--no-first-run", "--no-default-browser-check", "--disable-extensions", "--disable-sync", "--disable-component-update",
                "--disable-background-networking", "--disable-background-timer-throttling", "--disable-renderer-backgrounding",
                "--disable-backgrounding-occluded-windows", "--ignore-gpu-blocklist", "--window-size=1300,1300"]
        args += {"d3d11": ["--use-angle=d3d11"], "soft": ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"]}[gl]
        self.p = subprocess.Popen(args + ["about:blank"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        t = time.time()
        while time.time() - t < 20:
            try:
                v = json.load(urllib.request.urlopen(f"http://127.0.0.1:{self.port}/json/version", timeout=1))
                break
            except Exception: time.sleep(0.1)
        else:
            self.close()
            raise SystemExit("크롬이 뜨지 않았습니다")
        self.ver = v["Browser"]
        self.cdp = Cdp(v["webSocketDebuggerUrl"])

    def page(self, name):
        """탭마다 저장 공간이 서로 다른 새 창 (동시에 돌려도 섞이지 않는다)"""
        ctx = self.cdp.call("Target.createBrowserContext")["browserContextId"]
        t = self.cdp.call("Target.createTarget", url="about:blank", browserContextId=ctx, newWindow=True)["targetId"]
        return Page(name, f"ws://127.0.0.1:{self.port}/devtools/page/{t}")

    def close(self):
        try: self.cdp.call("Browser.close", timeout=3)
        except Exception: pass
        try: self.p.wait(5)
        except Exception: pass
        if self.p.poll() is None:
            subprocess.run(["taskkill", "/PID", str(self.p.pid), "/T", "/F"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        # 이 임시 프로필을 쓰는 크롬만 골라 끈다 (다른 크롬은 건드리지 않는다)
        subprocess.run(["powershell", "-NoProfile", "-Command", "Get-CimInstance Win32_Process -Filter \"Name='chrome.exe'\" | Where-Object { $_.CommandLine -like '*%s*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"
                        % os.path.basename(self.dir)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(20):
            shutil.rmtree(self.dir, ignore_errors=True)
            if not os.path.exists(self.dir): return
            time.sleep(0.25)
        say("주의: 임시 프로필이 남았습니다", self.dir)


class Cdp:
    def __init__(self, url, on=None):
        self.ws = websocket.create_connection(url, timeout=60)
        self.ws.settimeout(None)
        self.n, self.wait, self.on, self.lk = 0, {}, on, threading.Lock()
        threading.Thread(target=self._pump, daemon=True).start()

    def _pump(self):
        try:
            while True:
                m = json.loads(self.ws.recv())
                if "id" in m:
                    q = self.wait.pop(m["id"], None)
                    if q: q.put(m)
                elif self.on: self.on(m["method"], m.get("params", {}))
        except Exception:
            for q in list(self.wait.values()): q.put({"error": {"message": "연결이 끊겼습니다"}})

    def call(self, method, timeout=40, **params):
        q = queue.Queue()
        with self.lk:
            self.n += 1
            i = self.n
            self.wait[i] = q
            self.ws.send(json.dumps({"id": i, "method": method, "params": params}))
        try: m = q.get(timeout=timeout)
        except queue.Empty: raise RuntimeError(f"{method}: {timeout}초 동안 답이 없음")
        if "error" in m: raise RuntimeError(f"{method}: {m['error'].get('message')}")
        return m["result"]


# window 에 심는 키 기록기: __held = 지금 눌린 키, __log = 지난 기록
RECORDER = """(() => { window.__held = {}; window.__log = [];
 const f = e => { const k = e.code || e.key; __log.push([e.type, k, Math.round(performance.now())]);
  if (e.type === 'keydown') __held[k] = 1; else delete __held[k]; };
 window.addEventListener('keydown', f, true); window.addEventListener('keyup', f, true); })();"""

LAYOUT = """(() => { const R = e => { const r = e.getBoundingClientRect(); return [r.left, r.top, r.width, r.height]; };
 const out = {vw: innerWidth, vh: innerHeight, btn: {}, cls: document.body.className, sx: scrollX, sy: scrollY,
  sw: document.documentElement.scrollWidth, sh: document.documentElement.scrollHeight};
 for (const id of %s) { const e = document.getElementById(id); if (!e) continue;
  const s = getComputedStyle(e), r = R(e), t = document.elementFromPoint(r[0] + r[2] / 2, r[1] + r[3] / 2);
  let op = 1; for (let p = e; p; p = p.parentElement) op *= +getComputedStyle(p).opacity;
  out.btn[id] = {r, shown: s.display !== 'none' && s.visibility !== 'hidden' && r[2] > 0 && op > 0.05, round: s.borderTopLeftRadius.includes('%%') ? parseFloat(s.borderTopLeftRadius) >= 50 : parseFloat(s.borderTopLeftRadius) >= r[2] / 2 - 1,
   top: !!t && (t === e || e.contains(t))}; }
 const c = document.getElementById('canvas'); out.canvas = c ? R(c) : null; out.px = c ? [c.width, c.height] : null; return out; })()""" % json.dumps(BTN)


class Page:
    def __init__(self, name, url):
        self.name, self.errors, self.fingers, self.shots = name, [], {}, 0
        self.cdp = Cdp(url, self._event)
        for d in ("Page", "Runtime", "Log"): self.cdp.call(d + ".enable")
        self.cdp.call("Page.addScriptToEvaluateOnNewDocument", source=RECORDER)
        self.cdp.call("Emulation.setFocusEmulationEnabled", enabled=True)

    def _event(self, m, p):
        if m == "Runtime.exceptionThrown":
            d = p["exceptionDetails"]
            self.errors.append("예외: " + str(d.get("exception", {}).get("description") or d.get("text"))[:300])
        elif m == "Runtime.consoleAPICalled" and p["type"] in ("error", "assert"):
            self.errors.append("console: " + " ".join(str(a.get("value", a.get("description", ""))) for a in p["args"])[:300])
        elif m == "Log.entryAdded" and p["entry"]["level"] == "error":
            self.errors.append("log: " + (p["entry"]["text"] + " " + p["entry"].get("url", ""))[:300])

    def js(self, code, timeout=40):
        r = self.cdp.call("Runtime.evaluate", timeout=timeout, expression=code, returnByValue=True, awaitPromise=True)
        if "exceptionDetails" in r: raise RuntimeError("JS: " + str(r["exceptionDetails"].get("exception", {}).get("description"))[:300])
        return r["result"].get("value")

    def device(self, dev):
        _, w, h, d = dev
        self.dev, self.dpr = dev, d
        land = w > h
        self.cdp.call("Emulation.setDeviceMetricsOverride", width=w, height=h, deviceScaleFactor=d, mobile=True, screenWidth=w, screenHeight=h,
                      screenOrientation={"type": "landscapePrimary" if land else "portraitPrimary", "angle": 90 if land else 0})
        self.cdp.call("Emulation.setTouchEmulationEnabled", enabled=True, maxTouchPoints=5)
        self.cdp.call("Emulation.setUserAgentOverride", userAgent=UA, platform="Linux armv81")

    def open(self, url):
        self.cdp.call("Page.navigate", url=url)
        self.until("document.readyState === 'complete' && location.href !== 'about:blank'", 20, "페이지 열기")

    def until(self, cond, sec, what):
        t = time.time()
        while time.time() - t < sec:
            try:
                if self.js(f"!!({cond})"): return time.time() - t
            except RuntimeError: pass
            time.sleep(0.1)
        raise RuntimeError(f"{what}: {sec}초 안에 되지 않음")

    def start(self):
        """시작 버튼을 눌러 게임이 뜰 때까지. 걸린 시간을 돌려준다."""
        if self.js("!!document.getElementById('go')"):
            self.until("(() => { const r = document.getElementById('go').getBoundingClientRect(); return r.width > 0; })()", 10, "시작 버튼 보이기")
            self.tap("go")
            return self.until("document.body.classList.contains('run')", 60, "게임 뜨기")
        return self.until("!document.getElementById('status')", 60, "게임 뜨기(옛 셸)")

    # ---- 손가락
    def center(self, id):
        r = self.js(f"(() => {{ const e = document.getElementById({json.dumps(id)}); if (!e) return null; const r = e.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2, r.width / 2, r.height / 2]; }})()")
        if not r or r[2] <= 0: raise RuntimeError(f"#{id} 가 없거나 보이지 않음")
        return r

    def _send(self, type):
        pts = [] if type == "touchCancel" else [{"x": x, "y": y, "id": i, "radiusX": 12, "radiusY": 12, "force": 0.5} for i, (x, y) in self.fingers.items()]
        self.cdp.call("Input.dispatchTouchEvent", type=type, touchPoints=pts)

    def down(self, x, y, id=0):
        self.fingers[id] = (x, y)
        self._send("touchStart")

    def move(self, x, y, id=0):
        self.fingers[id] = (x, y)
        self._send("touchMove")

    def up(self, id=0):
        rest = {k: v for k, v in self.fingers.items() if k != id}
        self.fingers = {id: self.fingers[id]} if id in self.fingers else {}
        if self.fingers: self._send("touchEnd")      # 떼는 손가락만 보낸다
        self.fingers = rest

    def cancel(self):
        self.fingers.clear()
        self._send("touchCancel")

    def press(self, id, finger=0, dx=0.0, dy=0.0):
        """버튼 가운데(또는 반지름의 dx, dy 배만큼 떨어진 곳)를 누른다"""
        x, y, rx, ry = self.center(id)
        self.down(x + rx * dx, y + ry * dy, finger)

    def tap(self, id, hold=0.09, gap=0.0):
        self.press(id)
        time.sleep(hold)
        self.up()
        if gap: time.sleep(gap)

    def walk(self, way, sec):
        dx, dy = {"up": (0, -0.65), "down": (0, 0.65), "left": (-0.65, 0), "right": (0.65, 0)}[way]
        self.press("stick", 0, dx, dy)
        time.sleep(sec)
        self.up()

    def held(self): return sorted(self.js("Object.keys(__held)"))

    # ---- 화면
    def shot(self, name=None):
        b = base64.b64decode(self.cdp.call("Page.captureScreenshot", format="png")["data"])
        if name:
            self.shots += 1
            with open(os.path.join(OPT.out, f"{self.name}_{self.shots:02d}_{name}.png"), "wb") as f: f.write(b)
        return Image.open(io.BytesIO(b)).convert("RGB")

    def game(self, name=None):
        """게임 화면만 480x270 으로"""
        im = self.shot(name)
        x, y, w, h = self.js("(() => { const r = document.getElementById('canvas').getBoundingClientRect(); return [r.left, r.top, r.width, r.height]; })()")
        k = im.width / self.dev[1]
        return np.asarray(im.crop([round(v * k) for v in (x, y, x + w, y + h)]).resize((480, 270), Image.BOX)).astype(int)


def diff(a, b):
    """눈에 띄게 바뀐 점의 비율 (%)"""
    return float((np.abs(a - b).max(axis=2) > 24).mean() * 100)


# ---------------------------------------------------------------- 배치
def layout_problems(L):
    bad, vw, vh = [], L["vw"], L["vh"]
    for id in BTN:
        b = L["btn"].get(id)
        if not b: bad.append(f"#{id} 없음"); continue
        if not b["shown"]: bad.append(f"#{id} 안 보임"); continue
        x, y, w, h = b["r"]
        if x < -0.5 or y < -0.5 or x + w > vw + 0.5 or y + h > vh + 0.5: bad.append(f"#{id} 화면 밖 ({x:.0f},{y:.0f} {w:.0f}x{h:.0f})")
        if min(w, h) < 43.9: bad.append(f"#{id} 작음 ({w:.0f}x{h:.0f})")
        if not b["top"]: bad.append(f"#{id} 다른 것에 가려짐")
    on = [(i, L["btn"][i]) for i in BTN if L["btn"].get(i, {}).get("shown")]
    for n, (i, a) in enumerate(on):
        for j, b in on[n + 1:]:
            (ax, ay, aw, ah), (bx, by, bw, bh) = a["r"], b["r"]
            if a["round"] and b["round"]:
                hit = ((ax + aw / 2 - bx - bw / 2) ** 2 + (ay + ah / 2 - by - bh / 2) ** 2) ** 0.5 < (aw + bw) / 2 - 0.5
            else: hit = ax < bx + bw - 0.5 and bx < ax + aw - 0.5 and ay < by + bh - 0.5 and by < ay + ah - 0.5
            if hit: bad.append(f"#{i} 와 #{j} 겹침")
    x, y, w, h = L["canvas"]
    if h <= 0 or abs(w / h / (16 / 9) - 1) > 0.01: bad.append(f"캔버스 비율 {w:.0f}x{h:.0f}")
    if x < -0.5 or y < -0.5 or x + w > vw + 0.5 or y + h > vh + 0.5: bad.append(f"캔버스 화면 밖 ({x:.0f},{y:.0f} {w:.0f}x{h:.0f})")
    if L["sx"] or L["sy"] or L["sw"] > vw or L["sh"] > vh: bad.append(f"스크롤 생김 ({L['sw']}x{L['sh']} > {vw}x{vh})")
    for i, b in on:
        bx, by, bw, bh = b["r"]
        if bx < x + w - 0.5 and x < bx + bw - 0.5 and by < y + h - 0.5 and y < by + bh - 0.5: bad.append(f"#{i} 가 게임 화면을 가림")
    return bad


def layout(pg, sec, name):
    L = pg.js(LAYOUT)
    bad = layout_problems(L)
    x, y, w, h = L["canvas"]
    check(sec, name, not bad, "; ".join(bad) or f"게임 화면 {w:.0f}x{h:.0f}")
    return L


def t_layout(chrome):
    pg = chrome.page("배치")
    pg.device(DEVICES[0])
    pg.open(OPT.url)
    check("배치", "?touch 없이도 터치 기기로 알아봄", "touch" in pg.js("document.body.className").split(), pg.js("document.body.className") or "body 에 클래스 없음")
    pg.shot("시작전")
    pg.start()
    time.sleep(2.5)
    for d in DEVICES:
        pg.device(d)
        time.sleep(0.7)
        pg.shot(d[0])
        layout(pg, "배치", f"{d[0]} {d[1]}x{d[2]}")
    # 전체 화면 버튼: 진짜 터치로 눌렀을 때 click 이 오는지
    pg.device(DEVICES[2])
    time.sleep(0.5)
    pg.js("window.__fc = 0; window.__fe = 0; document.getElementById('bF').addEventListener('click', () => __fc++); document.addEventListener('fullscreenchange', () => __fe++); 0")
    was = pg.js("!!document.fullscreenElement")
    pg.tap("bF", gap=1.0)
    n, now, ev = pg.js("__fc"), pg.js("!!document.fullscreenElement"), pg.js("__fe")
    check("배치", "#bF 를 터치하면 click 이 옴", n == 1, f"click {n}번")
    check("배치", "#bF 로 전체 화면이 바뀜", was != now, f"{was} → {now}, fullscreenchange {ev}번")
    # 처음부터 그 크기로 열었을 때의 시작 화면
    for d in (DEVICES[3], DEVICES[2]):
        pg.device(d)
        pg.open(OPT.url + "?touch=1")
        time.sleep(0.4)
        pg.shot(f"시작전_{d[0]}")
        ok = pg.js("(() => { const g = document.getElementById('go'); if (!g) return 'go 없음'; const r = g.getBoundingClientRect(); return r.width > 0 && r.left >= 0 && r.top >= 0 && r.right <= innerWidth && r.bottom <= innerHeight ? '' : `go ${r.left},${r.top} ${r.width}x${r.height}`; })()")
        check("배치", f"{d[0]} 시작 버튼이 화면 안", not ok, ok)
    return pg


# ---------------------------------------------------------------- 놀기
def t_play(chrome, dev):
    sec = "놀기 " + dev[0]
    pg = chrome.page(sec.replace(" ", "_"))
    pg.device(dev)
    pg.open(OPT.url)
    s = pg.start()
    check(sec, "시작 버튼 → 게임이 뜸", True, f"{s:.1f}초")
    time.sleep(3.0)
    a = pg.game("제목")
    check(sec, "제목 화면이 그려짐", a.std() > 8, f"밝기 변화 {a.std():.0f}")
    pg.tap("bZ", gap=0.7)
    b = pg.game("난이도")
    check(sec, "#bZ → 난이도 고르기", diff(a, b) > 1.5, f"{diff(a, b):.1f}% 바뀜")
    pg.tap("bZ", gap=2.0)
    c = pg.game("시작대사")
    check(sec, "#bZ → 새 이야기 시작", diff(b, c) > 5, f"{diff(b, c):.1f}% 바뀜")
    moved = False
    for n in range(OPT.skip):      # 대사가 끝날 때까지: 빨리 넘기기를 누르고 있다가 걸어 본다
        pg.press("bE")
        time.sleep(3.0)
        pg.up()
        for _ in range(3): pg.tap("bZ", gap=0.12)
        time.sleep(0.5)
        if walked(pg): moved = True; break
    pg.game("걸은뒤")
    check(sec, "#stick 으로 걸음", moved, f"대사 넘기기 {n + 1}번 뒤")
    a = pg.game()
    pg.tap("bX", gap=0.9)
    b = pg.game("메뉴")
    check(sec, "#bX → 메뉴 열림", diff(a, b) > 12, f"{diff(a, b):.1f}% 바뀜")
    check(sec, "눌린 채 남은 키 없음", not pg.held(), str(pg.held()))
    return pg


def walked(pg):
    """걸으면 바뀌고, 가만히 있으면 안 바뀌는 자리가 있는가. 늘 움직이는 목표 표시(!)와 그 둘레는 빼고 센다."""
    def px(a, b):
        d = np.abs(a.astype(int) - b.astype(int))
        return (d.max(axis=2) if d.ndim == 3 else d) > 24
    still = []
    for _ in range(5): still.append(pg.game()); time.sleep(0.15)
    busy = np.zeros_like(px(still[0], still[0]))
    for k in still[1:]: busy |= px(still[0], k)
    r = max(4, busy.shape[1] // 40)      # 표시가 다음에 움직일 둘레까지
    ys, xs = np.nonzero(busy)
    for y, x in set(zip((ys // r).tolist(), (xs // r).tolist())): busy[max(0, y - 1) * r:(y + 2) * r, max(0, x - 1) * r:(x + 2) * r] = True
    b = still[-1]
    pg.walk("right", 0.5); c = pg.game()
    pg.walk("left", 0.5); d = pg.game()
    top = max(diff(b, c), diff(c, d))
    mv = min((px(b, c) & ~busy).mean(), (px(c, d) & ~busy).mean()) * 100
    if OPT.v: say(f"    {pg.name}: 늘 움직이는 자리 {busy.mean() * 100:.1f}%, 걸어서 바뀐 자리 {mv:.2f}%")
    if top > 5:      # 사람 하나가 움직인 것치고 너무 많이 바뀜: 설명 창이나 장면이 넘어간 것이다. 설명 창이면 X 로 닫는다
        pg.tap("bX", gap=0.8)
        return False
    return mv > 0.1


# ---------------------------------------------------------------- 회전·손가락
def t_rotate(chrome):
    sec = "회전"
    pg = chrome.page(sec)
    P, L = DEVICES[1], DEVICES[2]
    pg.device(P)
    pg.open(OPT.url)
    pg.start()
    time.sleep(1.5)

    def keys(name, want):
        t = time.time()      # 느린 컴퓨터에서도 되도록 1.5초까지 기다리고, 그대로 유지되는지 한 번 더 본다
        while pg.held() != sorted(want) and time.time() - t < 1.5: time.sleep(0.04)
        time.sleep(0.12)
        h = pg.held()
        return check(sec, name, h == sorted(want), f"눌린 키 {h}")

    # 방향: 짚으면 네 방향, 14px 넘게 끌면 대각선까지
    x, y, rx, ry = pg.center("stick")
    for name, dx, dy, k in (("오른쪽", 0.65, 0, "ArrowRight"), ("왼쪽", -0.65, 0, "ArrowLeft"), ("위", 0, -0.65, "ArrowUp"), ("아래", 0, 0.65, "ArrowDown"), ("비스듬히 오른쪽 위", 0.5, -0.46, "ArrowRight")):
        pg.press("stick", 0, dx, dy); keys(f"#stick {name} 짚기 → {k} 하나만", [k])
        pg.up(); keys(f"#stick {name} 떼면 풀림", [])
    pg.down(x + rx * 0.65, y); time.sleep(0.05)
    pg.move(x + rx * 0.5, y - ry * 0.5); keys("누른 채 비스듬히 끌기 → 대각선", ["ArrowRight", "ArrowUp"])
    pg.move(x, y - ry * 0.65); keys("누른 채 위로 끌기 → 위쪽 키만", ["ArrowUp"])
    pg.move(x - rx * 0.65, y); keys("누른 채 왼쪽으로 끌기 → 왼쪽 키만", ["ArrowLeft"])
    # 두 손가락
    pg.press("bZ", 1); keys("왼쪽 + #bZ 동시", ["ArrowLeft", "KeyZ"])
    pg.up(1); keys("#bZ 만 떼면 방향은 유지", ["ArrowLeft"])
    pg.press("bZ", 1); time.sleep(0.05)
    pg.up(0); keys("방향만 떼면 #bZ 는 유지", ["KeyZ"])
    pg.up(1); keys("둘 다 떼면 모두 풀림", [])
    # 밖으로 나가기, touchcancel
    for id, k in (("bZ", ["KeyZ"]), ("bX", ["KeyX"]), ("bE", ["KeyE", "ShiftLeft"])):
        pg.press(id); keys(f"#{id} 누름", k)
        bx, by, brx, bry = pg.center(id)
        pg.move(bx, by - bry * 4)
        time.sleep(0.12)
        out = pg.held()
        pg.up(); keys(f"#{id} 밖으로 끌고 나가 떼면 풀림 (떼기 전 {out})", [])
        pg.press(id); time.sleep(0.05)
        pg.cancel(); keys(f"#{id} touchcancel 뒤 풀림", [])
    # 아주 짧게 톡: 게임이 놓치지 않게 50ms 는 눌려 있어야 한다
    pg.js("__log.length = 0, 0")
    pg.press("bZ"); pg.up(); time.sleep(0.15)
    lg = pg.js("__log")
    ms = lg[1][2] - lg[0][2] if [e[0] for e in lg] == ["keydown", "keyup"] else -1
    check(sec, "#bZ 짧게 톡 → 한 번 눌리고 45ms 넘게 유지", ms >= 45, f"{ms}ms")
    pg.press("stick", 0, 0.65, 0); time.sleep(0.05)
    pg.move(pg.dev[1] - 3, 5); time.sleep(0.05)
    pg.up(); keys("#stick 에서 멀리 끌고 나가 떼면 풀림", [])
    pg.press("stick", 0, 0.65, 0); time.sleep(0.05)
    pg.cancel(); keys("#stick touchcancel 뒤 풀림", [])
    # 돌리기 (방향과 빨리 넘기기를 누른 채)
    for a, b in ((P, L), (L, P)):
        pg.press("stick", 0, 0.65, 0)
        pg.press("bE", 1)
        time.sleep(0.15)
        pg.device(b)
        time.sleep(0.7)
        note = pg.held()
        for f in list(pg.fingers): pg.up(f)
        keys(f"{a[0]}→{b[0]} 누른 채 돌리고 손을 떼면 모두 풀림 (돌린 직후 {note})", [])
        pg.shot(f"돌린뒤_{b[0]}")
        layout(pg, sec, f"{a[0]}→{b[0]} 돌린 뒤 배치")
        pg.press("bZ"); keys(f"{b[0]} 돌린 뒤에도 #bZ 가 눌림", ["KeyZ"])
        pg.up(); keys(f"{b[0]} #bZ 풀림", [])
    # 다른 앱으로 나갔다 오기
    pg.press("stick", 0, 0.65, 0); time.sleep(0.05)
    pg.js("window.dispatchEvent(new Event('blur')), 0")
    time.sleep(0.1)
    note = pg.held()
    pg.up(); keys(f"누른 채 다른 앱으로 나갔다 와도 남지 않음 (나간 직후 {note})", [])
    return pg


# ---------------------------------------------------------------- 전투
PUT_SAVE = """new Promise((ok, no) => { const o = indexedDB.open('/userfs', 21);
 o.onupgradeneeded = () => { const s = o.result.createObjectStore('FILE_DATA'); s.createIndex('timestamp', 'timestamp', {unique: false}); };
 o.onerror = () => no(o.error);
 o.onsuccess = () => { const t = o.result.transaction('FILE_DATA', 'readwrite'), s = t.objectStore('FILE_DATA');
  s.put({timestamp: new Date(), mode: 16895}, '/userfs/LanternKeeper');
  s.put({timestamp: new Date(), mode: 33206, contents: Uint8Array.from(atob('%s'), c => c.charCodeAt(0))}, '/userfs/LanternKeeper/save0.json');
  t.oncomplete = () => { o.result.close(); ok(1); }; t.onerror = () => no(t.error); }; })"""


def t_battle(chrome):
    dev = DEVICES[2]
    sec = "전투 " + dev[0]
    pg = chrome.page(sec.replace(" ", "_"))
    pg.device(dev)
    pg.open(OPT.url)
    with open(OPT.save, "rb") as f: pg.js(PUT_SAVE % base64.b64encode(f.read()).decode())
    pg.open(OPT.url + "?touch=1")
    pg.start()
    time.sleep(3.0)
    a = pg.game("제목")
    # 저장이 있으면 '이어하기' 줄이 더 생겨 둘째 줄(설정 → 새 이야기)과 셋째 줄이 달라진다. 저장 없는 제목과 견준다
    ref = chrome.page("전투_저장없음")
    ref.device(dev)
    ref.open(OPT.url)
    ref.start()
    time.sleep(3.0)
    m = diff(a[100:150, 160:320], ref.game("제목")[100:150, 160:320])
    ref.cdp.call("Page.close")
    if not check(sec, "저장을 넣으면 제목에 '이어하기'가 생김", m > 4, f"메뉴 자리 {m:.1f}% 다름"):
        check(sec, "이어하기 → 전투 → 공격", False, "저장을 읽지 못해 해 보지 못함")
        return pg
    pg.tap("bZ", gap=0.8)
    pg.game("이어하기")
    pg.tap("bZ", gap=2.2)
    b = pg.game("불러온뒤")
    check(sec, "이어하기로 불러옴", diff(a, b) > 20, f"{diff(a, b):.1f}% 바뀜")
    pg.walk("up", 0.7)
    pg.walk("right", 1.8)
    time.sleep(2.5)
    c = pg.game("전투시작")
    if not check(sec, "걸어가면 전투 시작", diff(b, c) > 40, f"{diff(b, c):.1f}% 바뀜"):
        check(sec, "#bZ 로 공격", False, "전투가 시작되지 않아 해 보지 못함")
        return pg
    prev, seen = c, 0
    for i in range(4):
        pg.tap("bZ", gap=0.8)
        d = pg.game(f"공격{i + 1}")
        seen += diff(prev, d) > 0.8
        prev = d
    time.sleep(1.5)
    d = pg.game("공격뒤")
    check(sec, "#bZ 로 명령을 고르고 공격", seen >= 2 and diff(c, d) > 1, f"4번 중 {seen}번 화면이 바뀜")
    return pg


# ---------------------------------------------------------------- 실행
def main():
    global OPT
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", default="", help="배치,놀기,회전,전투 가운데 일부")
    ap.add_argument("--web", default=os.path.join(ROOT, "dist", "web"))
    ap.add_argument("--out", default=os.path.join(SCRATCH, "touch"))
    ap.add_argument("--save", default=os.path.join(SCRATCH, r"apd141b\LanternKeeper\save0.json"))
    ap.add_argument("--gl", default="d3d11", choices=["d3d11", "soft"], help="soft: 그래픽 카드 없이 (느림)")
    ap.add_argument("--skip", type=int, default=12, help="대사 넘기기를 몇 번까지 해 볼지")
    ap.add_argument("-v", action="store_true")
    OPT = ap.parse_args()
    if hasattr(sys.stdout, "reconfigure"): sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    want = [s.strip() for s in OPT.only.split(",") if s.strip()] or SECTIONS
    if set(want) - set(SECTIONS): ap.error("--only 는 " + ", ".join(SECTIONS) + " 가운데서")
    os.makedirs(OPT.out, exist_ok=True)
    t0 = time.time()
    srv = Server(("127.0.0.1", 0), functools.partial(Quiet, directory=OPT.web))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    OPT.url = f"http://127.0.0.1:{srv.server_address[1]}/index.html"
    chrome = None
    try:
        chrome = Chrome(OPT.gl)
        jobs = []
        if "배치" in want: jobs.append(("배치", t_layout, ()))
        if "놀기" in want: jobs += [("놀기 " + d[0], t_play, (d,)) for d in (DEVICES[0], DEVICES[2])]
        if "회전" in want: jobs.append(("회전", t_rotate, ()))
        if "전투" in want: jobs.append(("전투", t_battle, ()))

        def run(name, fn, args):
            try:
                pg = fn(chrome, *args)
                errs = list(dict.fromkeys(pg.errors))
                check(name, "콘솔 오류 없음", not errs, " / ".join(errs[:4]))
            except Exception as e:
                if OPT.v: traceback.print_exc()
                check(name, "끝까지 돌아감", False, str(e))

        ts = [threading.Thread(target=run, args=j, daemon=True) for j in jobs]
        for t in ts:
            t.start()
            time.sleep(0.3)
        for t in ts: t.join(150)
        for t, j in zip(ts, jobs):
            if t.is_alive(): check(j[0], "시간 안에 끝남", False, "150초 넘음")
        ver = chrome.ver
    finally:
        if chrome: chrome.close()
        srv.shutdown()
        srv.server_close()
    say(f"\n{ver}, {time.time() - t0:.0f}초, 화면 {OPT.out}")
    for f in FAILS: say("  실패:", f)
    say(f"DONE fails={len(FAILS)}")
    sys.exit(1 if FAILS else 0)


if __name__ == "__main__":
    main()
