# 등불지기 - 잊힌 이름의 밤

Godot 4.8 / GDScript. `project.godot`을 열면 된다.

- `scripts/` 게임 코드 (`db.gd` 수치·적·아이템, `maps.gd` 지도, `story.gd` 이야기)
- `tests/` 자동 검증. 배포본에서 제외됨
- `dist/LanternKeeper/` Windows 배포본

검증: `.\tests\run.ps1 "--test-maps" -Headless` (그 밖에 `--test-ice`, `--test-resume`, `--test-story`, `--test-story normal`, `--test-balance 40`)

실제 키 입력 완주: `godot --headless --path . --fixed-fps 60 -- --test-play`

배포: `godot --headless --path . --export-release "Windows" dist/LanternKeeper/LanternKeeper.exe`

## 빠른 검증
- 최종 검증: `tests\final.ps1` - 체크포인트(`tests/ckpt`)에서 시작하는 구간들을 동시에 플레이하고 이음새를 비교한다(약 80초, 무음).
- 맵이나 이야기 순서를 바꿨으면 `tests\final.ps1 -Record` 로 체크포인트를 다시 기록한다(약 4분).
- 특정 기능만: `--test-tour <폴더> <battle|battle2|boss|groups|help|rest|acts>` 로 그 장면만 띄워 캡처한다.
