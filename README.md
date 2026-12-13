# 크래프톤 게임잼

마력 저울 · 왕국 전쟁. GDScript / Compatibility, Godot 4.8 stable에서 실행 확인.

1. Godot 프로젝트 매니저에서 **Import** → 이 폴더의 `project.godot`.
2. **F5**로 Swing State 로비를 연다. 우측 하단 톱니바퀴에서 영상 음량과 전체 화면을 조절한다. 톱니바퀴를 다시 누르거나 Esc로 설정을 닫는다.
3. **게임 시작**을 눌러 전투로 들어간다. 하단 손패에서 한 장을 가리켜 확대하고 저울의 예상 이동을 확인한 뒤 클릭한다.
4. 마력이 정확히 0이어도 손패가 남으면 계속 행동할 수 있다. 구슬이 최종 중심점을 넘거나 손패가 비거나 턴 종료를 누르면 제국이 반격한다. 적 HP가 처음 25 이하가 되면 보스가 출격하며 HP를 50으로 회복한다. 그 뒤 0으로 만들면 승리한다. 카드 7종과 전투 규칙은 [GDD](docs/design/GDD.md)에 있다.

- `game/main/lobby.tscn`이 로비, `game/main/main.tscn`이 전투 씬이다. 전투만 확인할 때는 전투 씬을 열고 F6으로 실행한다.
- `assets/`: 아트·오디오·폰트, 출처는 `docs/asset-register.csv`.
- `docs/`: GDD, 결정 기록, 플레이테스트 체크리스트.
- `tools/smoke.ps1`: 엔진 임포트와 초기 씬 부팅 검사. `powershell -ExecutionPolicy Bypass -File .\tools\smoke.ps1 -Godot 'C:\path\to\Godot_console.exe'` 형식으로 실행한다.

AI에게 작업을 시킬 때는 루트의 `AGENTS.md`와 작업 중인 하위 폴더의 `AGENTS.md`를 읽도록 한다. 첫 세팅은 로컬 Git `main`에서 시작한다.

## 기마 보스 렌더러

Windows x64에서는 Godot 4.8 표준 빌드와 Visual Studio C++ 도구로 기마 보스용 GDExtension을 빌드할 수 있다. 편집기와 실행 중인 게임을 닫고 저장소 루트의 PowerShell에서 실행한다.

```powershell
$godot = 'C:\path\to\Godot_v4.8-stable_win64_console.exe'
.\tools\build_knight.ps1 -Godot $godot
& $godot --disable-vsync --audio-driver Dummy --script res://tools/benchmark_battle.gd
```

- 빌드 스크립트는 설치된 Godot에서 헤더를 생성한다. 로컬 산출물은 `native/bin/`에만 두며 새로 받은 저장소에서는 한 번 빌드한다. 빌드 전에는 GDScript로 그린다.
- 마지막 측정 줄의 `native true sprite true`가 C++ 실행을 뜻한다. 명령 뒤에 `-- --fallback`을 붙이면 같은 장면에서 GDScript 경로를 검사한다.
- 벤치마크는 일반 전투, 전장 강제 갱신, 보스 전투, 화면 가르기를 각각 120프레임 예열하고 1,200프레임 측정한다. 수직 동기화를 끈 상태의 프레임 시간이며 게임의 실제 표시 주사율과 다르다.
- 캐릭터 도형을 수정할 때는 `native/knight.hpp`와 `game/main/mounted_boss.gd`를 함께 확인한다.
