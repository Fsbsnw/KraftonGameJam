# Swing State · 왕국 전쟁

**마력이 2일 때, 비용이 3인 카드를 내도 됩니다.** 대신 초과한 마력은 다음 턴에 적이 씁니다. 마력을 아껴도 남은 만큼 적에게 넘어갑니다.

《Swing State》는 2026년 12월 크래프톤 게임잼에서 팀으로 만든 **1인용 턴제 카드 전략 게임**입니다. 아르카디아 왕국을 지휘해 발하임 제국의 기마 보스를 쓰러뜨리세요.

![첫 턴에 경계선 돌파를 가리킨 화면. 마력 구슬은 중심점 왼쪽 두 칸에 있고, 사용 후 위치는 오른쪽 한 칸에 반투명하게 표시된다.](docs/screenshots/mana-preview.webp)

## 첫 턴에 어떤 카드를 낼까?

위 화면에서 왕국의 남은 마력은 **2**입니다. 오른쪽의 **적 시작 마력 4**는 지금 바로 턴을 끝냈을 때의 값입니다. 손패에 마우스를 올리면 반투명 구슬이 카드를 쓴 뒤의 위치를 보여 줍니다.

| 위 손패에서 선택한 행동 | 제국이 받는 피해 | 제국의 다음 턴 시작 마력 |
|---|---:|---:|
| 바로 턴 종료 | 0 | 4 |
| 긴급 보급 → 경계선 돌파 → 턴 종료 | 9 | 2 |
| 경계선 돌파 | **17** | **3** |
| 천벌의 메테오 | 21 | 6 |

**경계선 돌파**는 남은 마력보다 비용이 클 때 기본 피해 9에 8을 더합니다. **긴급 보급**으로 마력을 1 채우고 나서 쓰면 비용 3을 정확히 맞출 수 있습니다. 적에게 마력을 넘기지 않는 대신 추가 피해 8을 포기하는 선택입니다.

### 마력 저울과 승리 조건

- 양쪽은 각각 7종 9장으로 구성된 덱에서 매 턴 5장을 뽑습니다. 한 턴에 네 번째로 내는 카드부터는 각 카드의 기본 비용에 1을 더합니다.
- 구슬이 중심점에 딱 닿으면 마력이 0이어도 카드를 더 낼 수 있습니다. 카드 효과를 모두 적용한 뒤 중심점을 넘으면 턴이 끝나고, **구슬과 중심점 사이의 거리**만큼 상대에게 마력이 넘어갑니다.
- 성의 HP가 75, 50, 25의 각 기준선까지 떨어지거나 그 아래로 내려가면 **브레이크**가 발생합니다. 중심점이 공격한 쪽에 유리하게 한 칸 움직이고 다음 턴에도 그 위치를 유지합니다.
- 제국 HP가 처음 25 이하로 떨어지면 기마 보스가 출격하고 제국 HP가 50으로 회복됩니다. 이후 제국 HP를 0으로 만들면 승리하고, 왕국 HP가 먼저 0이 되면 패배합니다.

## 개발 기여 · Fsbsnw

게임잼에서 공동 제작한 버전은 이 저장소의 [`jam-original` 태그](https://github.com/Fsbsnw/KraftonGameJam/tree/jam-original)에 보관하고, 이후 개인 작업은 `main`에서 이어갑니다.

| 분야 | 담당한 작업 |
|---|---|
| 전투 시스템 | [마력 저울과 카드 전투의 초기 구조](https://github.com/Fsbsnw/KraftonGameJam/commit/a07f6159995fa8585cb807c366ac118e5bf7ba34)를 구현하고, 손패와 마력 표시를 다듬었습니다. |
| 제국 AI | [손패에서 가능한 카드 순서와 턴 종료를 비교](https://github.com/Fsbsnw/KraftonGameJam/commit/714c46f5969f8d2b9b39406cfcc4c6e25723a244)하도록 개선했습니다. 이번 턴에 이길 수 있으면 가장 짧은 순서를 고르고, 그 외에는 피해량과 왕국에 넘겨줄 마력을 함께 따집니다. |
| 전장과 보스 | [병사 대형과 전투 동작](https://github.com/Fsbsnw/KraftonGameJam/commit/8d1ca85694b83c25eef553729c76beaa28cb8e66), [성의 단계별 붕괴](https://github.com/Fsbsnw/KraftonGameJam/commit/6d92fbd23c188e8ba8902ff037499c89abde9261), [기마 보스 전환](https://github.com/Fsbsnw/KraftonGameJam/commit/59922c2458db59e82479e2e4b3140c7f75732427)을 구현했습니다. |
| 타격감과 화면 연출 | [메테오 암전과 보스 전투 음악 전환](https://github.com/Fsbsnw/KraftonGameJam/commit/d93ec005a8cc8a6215bc0b0bc2a80ff1130d854e)을 적용하고, [화살 궤적과 타격 효과, 튜토리얼과 승패 창 애니메이션](https://github.com/Fsbsnw/KraftonGameJam/commit/2a73d3f9e1b734a34720c038d49b24314d7fb7da)을 다듬었습니다. |

| 천벌의 메테오 | 기마 보스의 등장 공격 |
|:---:|:---:|
| ![전장이 어두워지고 제국 병사 위로 떨어지는 운석](docs/screenshots/meteor.webp) | ![기마 보스가 착지하며 전선을 가르는 순간](docs/screenshots/boss-entrance.webp) |

## 실행과 조작

[Godot 4.8 표준 빌드](https://godotengine.org/download/archive/4.8-stable/)와 Compatibility 렌더러를 사용합니다. 기본 실행에는 GDScript만 있으면 됩니다.

1. Godot 프로젝트 매니저에서 **Import**를 누르고 [`project.godot`](project.godot)을 선택합니다.
2. **F5**로 로비를 열고 **게임 시작**을 누릅니다. 오른쪽 아래 톱니바퀴에서 음량과 전체 화면을 조절하고 **Esc**로 설정을 닫습니다.
3. 카드에 마우스를 올려 이동을 미리 보고 **클릭**해 사용합니다. 원하는 시점에 **턴 종료**를 누르고, 규칙이 궁금하면 **F2**로 전투 안내를 다시 엽니다.

<details>
<summary>로비와 전투 안내 화면 보기</summary>

| 로비 | 첫 손패를 받은 뒤 나오는 전투 안내 |
|:---:|:---:|
| ![게임 시작 버튼과 오른쪽 아래 설정 버튼이 있는 로비](docs/screenshots/lobby.webp) | ![기사단장이 양쪽 성과 승리 조건을 설명하는 첫 안내](docs/screenshots/tutorial.webp) |

</details>

일부 효과음과 환경음은 개발 PC의 로컬 음원 폴더를 사용합니다. 해당 폴더가 없으면 이 소리와 F3 사운드 검수 기능이 비활성화됩니다. [에셋 출처와 사용 조건](docs/asset-register.csv)

## 개발 자료

- [전투 규칙과 카드별 수치](docs/design/GDD.md) · [설계 결정 기록](docs/decisions.md) · [자동 전투와 프레임 측정 결과](docs/battle-audit.md) · [플레이테스트 체크리스트](docs/playtest-checklist.md)
- [로비 씬](game/main/lobby.tscn)에서 [전투 씬](game/main/main.tscn)으로 진입합니다. 전투 씬만 실행하려면 해당 씬을 열고 **F6**을 누릅니다. 디버그 실행 중 **F1**로 보스 등장을 미리 볼 수 있습니다.
- [전투 규칙과 제국 AI](game/main/battle.gd) · [마력 저울과 체력 표시](game/main/battle_hud.gd) · [전장 렌더링](game/main/field.gd) · [보스 등장 연출](game/main/boss_entrance.gd)
- AI와 작업할 때는 [루트 작업 지침](AGENTS.md)과 작업할 하위 폴더의 `AGENTS.md`를 먼저 읽습니다.

<details>
<summary>PowerShell에서 임포트, 부팅, 카드 규칙 검사하기</summary>

저장소 루트에서 `$godot`을 설치한 콘솔 실행 파일 경로로 바꿔 실행합니다.

```powershell
$godot = 'C:\path\to\Godot_v4.8-stable_win64_console.exe'
.\tools\smoke.ps1 -Godot $godot
& $godot --headless --path . --script res://tools/test_cards.gd
```

</details>

<details>
<summary>선택 사항 · Windows x64에서 기마 보스 C++ 렌더러 빌드 및 비교</summary>

기본 렌더러는 GDScript로 기마 보스를 그립니다. Godot 4.8 표준 빌드와 Visual Studio C++ 도구가 있으면 GDExtension을 빌드할 수 있습니다. 편집기와 실행 중인 게임을 닫고 저장소 루트의 PowerShell에서 실행합니다.

```powershell
$godot = 'C:\path\to\Godot_v4.8-stable_win64_console.exe'
.\tools\build_knight.ps1 -Godot $godot
& $godot --disable-vsync --audio-driver Dummy --script res://tools/benchmark_battle.gd
& $godot --disable-vsync --audio-driver Dummy --script res://tools/benchmark_battle.gd -- --fallback
```

- 빌드 스크립트가 설치된 Godot에서 헤더를 생성합니다. 새로 받은 저장소에서 한 번 빌드하고, 로컬 산출물은 `native/bin/`에만 둡니다.
- 첫 측정의 마지막 줄에 `native true sprite true`가 나오면 C++ 경로가 활성화된 상태입니다. 마지막 명령의 `--fallback`은 같은 장면을 GDScript로 측정합니다.
- 일반 전투, 전장 강제 갱신, 보스 전투, 화면 가르기를 각각 120프레임 예열한 뒤 1,200프레임 측정합니다. 수직 동기화를 끄고 측정한 프레임 시간은 실제 화면 주사율과 구분해 해석합니다.
- 캐릭터 도형을 수정할 때는 [C++ 구현](native/knight.hpp)과 [GDScript 구현](game/main/mounted_boss.gd)을 함께 확인합니다.

</details>
