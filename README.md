# 크래프톤 게임잼

마력 저울 · 왕국 전쟁. GDScript / Compatibility, Godot 4.8 stable에서 실행 확인.

1. Godot 프로젝트 매니저에서 **Import** → 이 폴더의 `project.godot`.
2. **F5**로 Swing State 로비를 연다. 우측 하단 톱니바퀴에서 영상 음량과 전체 화면을 조절한다. 톱니바퀴를 다시 누르거나 Esc로 설정을 닫는다.
3. **게임 시작**을 눌러 전투로 들어간다. 하단 손패에서 한 장을 가리켜 확대하고 저울의 예상 이동을 확인한 뒤 클릭한다.
4. 황금 받침점을 넘기거나 턴 종료를 누르면 제국이 반격한다. 적 HP를 먼저 0으로 만들면 승리한다. 세부 규칙은 [GDD](docs/design/GDD.md)에 있다.

- `game/main/lobby.tscn`이 로비, `game/main/main.tscn`이 전투 씬이다. 전투만 확인할 때는 전투 씬을 열고 F6으로 실행한다.
- `assets/`: 아트·오디오·폰트, 출처는 `docs/asset-register.csv`.
- `docs/`: GDD, 결정 기록, 플레이테스트 체크리스트.
- `tools/smoke.ps1`: 엔진 임포트와 초기 씬 부팅 검사. `powershell -ExecutionPolicy Bypass -File .\tools\smoke.ps1 -Godot 'C:\path\to\Godot_console.exe'` 형식으로 실행한다.

AI에게 작업을 시킬 때는 루트의 `AGENTS.md`와 작업 중인 하위 폴더의 `AGENTS.md`를 읽도록 한다. 첫 세팅은 로컬 Git `main`에서 시작한다.
