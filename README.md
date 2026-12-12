# 용사 때려치우고 마왕합니다

Godot 프로젝트 매니저에서 project.godot을 열고 F5를 누른다. GDScript와 Compatibility 렌더러를 사용하며 로컬 검증 버전은 Godot 4.8 stable이다.

- Space 또는 오프닝 컷 클릭으로 시작한다. 다섯 면접에서 제한 턴 안에 HP를 0으로 만든다.
- WASD·방향키·인접 칸 클릭으로 이동한다. Space는 사직서, E는 도발, Q는 층당 한 번 쓰는 독약이다.
- 전투 중에는 화면 오른쪽 버튼으로도 스킬을 쓸 수 있다. 보상과 경로는 숫자 키나 클릭으로 선택한다. 엔딩에서 R을 누르면 처음부터 다시 지원한다.
- 세부 규칙은 [GDD](docs/design/GDD.md), 변경 이유는 [결정 기록](docs/decisions.md)에 있다.
- 임포트와 부팅은 tools/smoke.ps1에 -Godot 인자로 콘솔 실행 파일 경로를 넘겨 확인한다.
