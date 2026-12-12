# 크래프톤 게임잼

Godot 4.7.2 / GDScript / Compatibility. 이 저장소는 새 게임을 위한 시작점이며 아직 게임 규칙은 정하지 않았다.

1. Godot 프로젝트 매니저에서 **Import** → 이 폴더의 `project.godot`.
2. **F5**를 눌러 스타터 씬을 실행한다. `KRAFTON Game Jam | Starter scene`이 보이면 정상이다.
3. `docs/design/GDD.md`에서 한 줄 콘셉트, 반복 행동, 성공·실패, 첫 판의 합격 기준부터 정한다.

- `game/main/`: 시작 씬. 이후 기능별 코드·씬은 `game/` 아래 같은 폴더에 둔다.
- `assets/`: 아트·오디오·폰트, 출처는 `docs/asset-register.csv`.
- `docs/`: GDD, 결정 기록, 플레이테스트 체크리스트.
- `tools/smoke.ps1`: 엔진 임포트와 초기 씬 부팅 검사. `powershell -ExecutionPolicy Bypass -File .\tools\smoke.ps1 -Godot 'C:\path\to\Godot_console.exe'` 형식으로 실행한다.

AI에게 작업을 시킬 때는 루트의 `AGENTS.md`와 작업 중인 하위 폴더의 `AGENTS.md`를 읽도록 한다. 첫 세팅은 로컬 Git `main`에서 시작한다.