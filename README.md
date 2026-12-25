# 등불지기 - 잊힌 이름의 밤

Godot 4.8 / GDScript. `project.godot`을 열면 된다.

- `scripts/` 게임 코드 (`db.gd` 수치·적·아이템, `maps.gd` 지도, `story.gd` 이야기)
- `tests/` 자동 검증. 배포본에서 제외됨
- `dist/LanternKeeper/` Windows 배포본

검증: `.\tests\run.ps1 "--test-maps" -Headless` (그 밖에 `--test-ice`, `--test-resume`, `--test-story`, `--test-story normal`, `--test-balance 40`)

실제 키 입력 완주: `godot --headless --path . --fixed-fps 60 -- --test-play`

배포: `godot --headless --path . --export-release "Windows" dist/LanternKeeper/LanternKeeper.exe`