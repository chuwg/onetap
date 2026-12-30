# onetap

3초 안에 적고 한 번 탭해서 끝내는 할 일 앱. SwiftUI + SwiftData, 아이폰 전용(iOS 17+), 서버 없음.
할일·결정 이력은 옵시디언 `03-개발/onetap/onetap.md`, 기획서는 https://claude.ai/artifact/R7UKMjNivUY1kMTsUSuxQb

## 명령

- 프로젝트 생성: `xcodegen generate` — `project.yml`이 원본이고 `.xcodeproj`는 커밋하지 않는다. 파일을 추가하거나 설정을 바꾸면 다시 실행한다.
- 테스트: `xcodebuild test -project onetap.xcodeproj -scheme onetap -destination 'platform=iOS Simulator,name=iPhone 17'`
- 화면 확인: 앱을 `-sample` 인자로 실행하면 메모리에만 있는 예시 데이터로 뜬다(Debug 빌드만).
- 배포: `tool/release_build.sh`(만들기만), `--check`(애플 검사), `--upload`(올리기). 올릴 때마다 `project.yml`의 `CURRENT_PROJECT_VERSION`을 1 올린다. 배포용 프로파일 "Onetap AppStore"·"Onetap Widget AppStore"가 이 맥에 있어야 한다.
- 앱 아이콘: `swift tool/make_icon.swift App/Assets.xcassets/AppIcon.appiconset` — 그림은 스크립트를 고쳐서 다시 만든다.

## 구조

- `App/` 앱 화면, `Widget/` 위젯, `Shared/` 둘이 함께 쓰는 모델·저장소, `Tests/` 단위 테스트, `UITests/` 화면을 직접 누르는 테스트

## 테스트 주의

- 시뮬레이터에서 단축어를 누르면 "실행할 수 없음"이 뜬다 — 시뮬레이터용 앱에 개발팀 서명이 없어서다. 개발 인증서로 다시 서명해 설치하면 된다.
- `xcodebuild`에 `-collect-test-diagnostics never`를 붙인다 — 없으면 실패한 테스트가 있을 때 끝나지 않고 멈출 수 있다.

## 확정된 결정

- 번들 ID `com.chuwg.onetap`, 위젯 `com.chuwg.onetap.widget`, App Group `group.com.chuwg.onetap`.
- 근무 기능은 넣지 않는다 — 근무는 change가 캘린더에 써 주는 일정으로만 보인다. 공개 저장소이므로 실제 근무표를 코드·문서·테스트에 적지 않는다.
- 일정은 아이폰 캘린더에서 읽기만 한다. 할 일은 이 앱에만 저장한다(미리알림 연동 없음).
- 월간 위젯은 근무를 색칠하지 않고 고른 캘린더의 일정(색 상자)과 할 일(글자)을 보여 준다. 거의 매일 있는 캘린더 하나는 설정에서 골라 날짜 옆에 두 글자로만 보인다(`CalendarReader.badge`). 캘린더 설정은 위젯도 읽도록 App Group에 둔다(`CalendarReader`).
- SwiftData 모델은 모든 속성에 기본값을 두고, 관계는 옵셔널로, 고유 제약은 쓰지 않는다 — iCloud 동기화의 조건이다.
- 하루는 자정에 바뀐다(`DayClock`). 화면에서 쓰는 오늘은 `Router.today`를 따른다.
- 날짜 없는 할 일은 오늘 화면에 나오지 않는다("언젠가" 상자 몫).
- 빠른 추가의 날짜 인식 기준은 `Tests/QuickAddParserTests.swift`의 문장 목록이다. 규칙을 바꾸면 문장부터 추가한다.
- 오전·오후를 안 적으면 1~7시는 오후, 8~11시는 오전(오늘 이미 지났으면 오후)으로 본다. 날짜를 안 적으면 오늘, 그 시각이 지났으면 내일이다.
- 색은 `Shared/Theme.swift`에 있는 것만 쓴다(크림 바탕, 산호색 강조, 밝은·어두운 화면 한 쌍). 캐릭터(`Buddy`)는 인사말과 빈 화면에만 쓴다.
- 상세·추가·날짜 창은 `Router`를 거쳐 `RootView` 한 곳에서만 연다.
- 목록을 지워도 안에 있던 할 일은 남긴다.
- 시간을 적은 할 일만 알림을 보낸다. 미리 알림(`earlyMinutes`)을 골라도 적은 시각의 알림은 그대로 온다. 예약은 저장할 때마다 `Reminders`가 전부 다시 맞추고, 권한은 처음 시간을 적어 저장할 때 묻는다. `-sample` 실행에서는 알림·캘린더·iCloud를 건드리지 않는다.
- 반복은 끝낼 때 다음 차례를 새 할 일로 만든다. 밀린 차례는 쌓지 않고, 밀기·끌기로 옮긴 것은 이번만으로 본다(`repeatAnchor`).
- iCloud(`iCloud.com.chuwg.onetap`)와 맞추는 것은 앱만 한다. 위젯은 같은 저장소를 iCloud 없이 연다. 앱스토어·TestFlight에 올리기 전에 CloudKit 콘솔에서 스키마를 Production에 배포해야 한다. 개발용 스키마에는 값이 한 번이라도 저장된 속성만 생기므로, 모델에 속성을 더하면 콘솔에서 `CD_<속성>`(글자면 `CD_<속성>_ckAsset`도)이 있는지 보고 없으면 넣은 뒤 배포한다.
- 저장은 `TaskActions`를 거친다 — 위젯과 알림이 거기서 함께 갱신된다. 위젯·알림에서 끝낸 것은 `Store.wasChangedOutside`로 앱에 알려 다시 읽게 한다.
- 시리 호출 문구(`AppShortcutsProvider`)는 넣지 않는다 — "할 일 추가"가 미리알림으로 가서 뺐다. 단축어 앱용 동작만 둔다.
- 테마·꾸미기, 태그·필터 조합, 통계 대시보드는 넣지 않는다.
