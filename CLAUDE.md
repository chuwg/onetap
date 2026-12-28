# onetap

3초 안에 적고 한 번 탭해서 끝내는 교대근무자용 할 일 앱. SwiftUI + SwiftData, 아이폰 전용(iOS 17+), 서버 없음.
할일·결정 이력은 옵시디언 `03-개발/onetap/onetap.md`, 기획서는 https://claude.ai/artifact/R7UKMjNivUY1kMTsUSuxQb

## 명령

- 프로젝트 생성: `xcodegen generate` — `project.yml`이 원본이고 `.xcodeproj`는 커밋하지 않는다. 파일을 추가하거나 설정을 바꾸면 다시 실행한다.
- 테스트: `xcodebuild test -project onetap.xcodeproj -scheme onetap -destination 'platform=iOS Simulator,name=iPhone 17'`
- 화면 확인: 앱을 `-sample` 인자로 실행하면 메모리에만 있는 예시 데이터로 뜬다(Debug 빌드만).

## 구조

- `App/` 앱 화면, `Widget/` 위젯, `Shared/` 둘이 함께 쓰는 모델·저장소, `Tests/` 단위 테스트, `UITests/` 화면을 직접 누르는 테스트

## 테스트 주의

- `xcodebuild`에 `-collect-test-diagnostics never`를 붙인다 — 없으면 실패한 테스트가 있을 때 끝나지 않고 멈출 수 있다.

## 확정된 결정

- 번들 ID `com.chuwg.onetap`, 위젯 `com.chuwg.onetap.widget`, App Group `group.com.chuwg.onetap`.
- 근무와 일정은 아이폰 캘린더에서 읽기만 한다. 할 일은 이 앱에만 저장한다(미리알림 연동 없음).
- 근무(주간·야간·휴무)는 '근무' 캘린더에서 읽는다. 근무가 없는 달은 근무 패턴으로 채워 흐리게 보여 준다. 근무 패턴은 앱 설정에서 정하고, 공개 저장소이므로 코드·문서·테스트에 실제 근무표를 적지 않는다.
- 월간 위젯은 기본 캘린더 일정만 글자로, '근무'는 칸 색으로만 보여 준다.
- SwiftData 모델은 모든 속성에 기본값을 두고, 관계는 옵셔널로, 고유 제약은 쓰지 않는다 — 2차의 iCloud 동기화 대비.
- 하루는 새벽 4시에 바뀐다(`DayClock`). 시간 없는 할 일은 적힌 날짜 그대로 본다.
- 날짜 없는 할 일은 오늘 화면에 나오지 않는다("언젠가" 상자 몫).
- 빠른 추가의 날짜 인식 기준은 `Tests/QuickAddParserTests.swift`의 문장 목록이다. 규칙을 바꾸면 문장부터 추가한다.
- 오전·오후를 안 적으면 1~7시는 오후, 8~11시는 오전(오늘 이미 지났으면 오후)으로 본다. 날짜를 안 적으면 오늘, 그 시각이 지났으면 내일이다.
- 근무표를 모를 때 "다음 휴무" 같은 말은 날짜로 바꾸지 않고 제목에 둔다.
- 시간을 적은 할 일만 알림을 보낸다.
- 테마·꾸미기, 태그·필터 조합, 통계 대시보드는 넣지 않는다.
