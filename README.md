# 등불지기 - 잊힌 이름의 밤

![등불지기](docs/상점/대표이미지/header_920x430.png)

등불제 밤, 쌍둥이 한별이 사라졌다. 그리고 아무도 한별을 기억하지 못한다. 약점을 찾아 방패를 깨는 턴제 전투와, 잊힌 이름을 되찾아 가는 이야기 중심 2D RPG. 한국어 전용.

## ▶ [브라우저에서 바로 플레이](https://morganlee0108.github.io/LanternKeeper/)
설치 없이 PC와 휴대폰에서 된다. 처음에 50MB쯤 받는다. PC는 이동 방향키/WASD, 결정 Z, 취소·메뉴 X. 휴대폰은 화면에 버튼이 나오며, 가로로 돌리면 화면이 더 크다. 저장은 쓰던 브라우저에 남으므로 방문 기록과 사이트 데이터를 지우면 함께 사라진다.

**내려받아서 하기 (Windows 64비트):** [Releases](../../releases) 에서 `LanternKeeper_v1.4.1_win64.zip` 을 받아 압축을 풀고 `LanternKeeper.exe` 를 실행한다.

![전투](docs/상점/스크린샷/01_boss_tengu.png)
![탐험](docs/상점/스크린샷/02_explore_ruins_light.png)

## 올려 둔 것
- 이 저장소: 게임 코드, 에셋, 시험, 기획·회의 기록, 상점 자료, 전체 커밋 기록
- [Releases](../../releases): 버전별 Windows 배포본, `raw-data` 에 에셋 원본 압축과 개발 원자료

## 만든 방법과 외부 에셋
- 코드, 시나리오, 맵은 생성형 AI(Claude)로 만들었다.
- 그래픽·음악·효과음: Ninja Adventure Asset Pack - Pixel-Boy & AAA (CC0)
- 글꼴: Galmuri - Lee Minseo (SIL OFL 1.1) / 엔진: Godot Engine (MIT)
- 라이선스 전문은 `licenses/` 에 있다.

## 개발
Godot 4.8 / GDScript. `project.godot`을 열면 된다.

- `scripts/` 게임 코드 (`db.gd` 수치·적·아이템, `maps.gd` 지도, `story.gd` 이야기)
- `tests/` 자동 검증. 배포본에서 제외됨
- `dist/LanternKeeper/` Windows 배포본

검증: `.\tests\run.ps1 "--test-maps" -Headless` (그 밖에 `--test-ice`, `--test-resume`, `--test-story`, `--test-story normal`, `--test-balance 40`)

실제 키 입력 완주: `godot --headless --path . --fixed-fps 60 -- --test-play`

배포: `godot --headless --path . --export-release "Windows" dist/LanternKeeper/LanternKeeper.exe`

웹판: `python web/build_web.py` 로 소리와 글꼴을 가볍게 해서 `dist/web` 에 묶고(원본 에셋은 그대로), 그 폴더를 `gh-pages` 브랜치에 올린다. 터치 버튼은 `web/shell.html`, 휴대폰 흉내 시험은 `python tests/web_touch.py`.

## 빠른 검증
- 최종 검증: `tests\final.ps1` - 체크포인트(`tests/ckpt`)에서 시작하는 구간들을 동시에 플레이하고 이음새를 비교한다(약 80초, 무음).
- 맵이나 이야기 순서를 바꿨으면 `tests\final.ps1 -Record` 로 체크포인트를 다시 기록한다(약 4분).
- 특정 기능만: `--test-tour <폴더> <battle|battle2|boss|groups|help|rest|acts>` 로 그 장면만 띄워 캡처한다.
