# Swing State · 왕국 전쟁

**마력이 2일 때, 비용이 3인 카드를 내도 됩니다.** 대신 초과한 마력은 다음 턴에 적이 씁니다. 마력을 아껴도 남은 만큼 적에게 넘어갑니다.

《Swing State》는 2026년 12월 12일 제3 회 크래프톤 정글 게임잼에서 기획자 한 명과 개발자 두 명이 함께 만든 **1인용 턴제 카드 전략 게임**입니다. 아르카디아 왕국을 지휘해 발하임 제국의 기마 보스를 쓰러뜨리세요.

**[Windows 64비트 게임 다운로드 · v1.0.0 (ZIP)](https://github.com/Fsbsnw/KraftonGameJam/releases/download/v1.0.0/Swing-State-v1.0.0-Windows-x64.zip)** · [릴리스 정보](https://github.com/Fsbsnw/KraftonGameJam/releases/tag/v1.0.0)

ZIP 전체를 압축 해제하고 `Swing State.exe`를 실행하세요. 같은 폴더에 `Swing State.pck`가 있으면 Godot 설치 없이 플레이할 수 있습니다.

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

## 제작진과 협업 방식

| 역할 | 참여자 | 작업 내용 |
|---|---|---|
| 게임 기획 | **서지연** | 게임 전반의 기획과 기능 설계, 카드 밸런싱, 스토리 구성 |
| 공동 개발 및 연출 | **Fsbsnw**, **lizhucheng1165** | 모든 게임 기능의 공동 구현, 전투 연출과 화면·음향 효과 등 세부 요소 제작 |

두 개발자는 모니터 두 대를 나란히 놓고 서지연 님의 기획을 게임 화면에 어떻게 담을지 함께 고민했습니다. 메테오가 떨어질 때의 암전부터 기마 보스가 등장할 때의 화면 확대와 음악 전환까지, 서로의 화면을 보며 연출을 다듬었습니다.

각자의 AI 사용 한도를 최대한 활용하기 위해 두 컴퓨터에서 AI에 구현을 요청했습니다. 함께 정한 동작과 연출을 설명하고, 결과를 확인한 뒤 수정할 점을 의논하는 과정을 반복했습니다. 각 커밋에는 그때 변경 사항을 기록한 한 사람의 이름만 남아 있습니다.

| 천벌의 메테오 | 기마 보스의 등장 공격 |
|:---:|:---:|
| ![전장이 어두워지고 제국 병사 위로 떨어지는 운석](docs/screenshots/meteor.webp) | ![기마 보스가 착지하며 전선을 가르는 순간](docs/screenshots/boss-entrance.webp) |

## Godot에서 실행하기

소스 코드로 실행할 때는 [Godot 4.8 표준 빌드](https://godotengine.org/download/archive/4.8-stable/)와 Compatibility 렌더러를 사용합니다. 기본 실행에는 GDScript만 있으면 됩니다.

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

게임잼에서 공동 제작한 버전은 이 저장소의 [`jam-original` 태그](https://github.com/Fsbsnw/KraftonGameJam/tree/jam-original)에 보관하고, 이후 개인 작업은 `main`에서 이어갑니다.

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
