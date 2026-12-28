# onetap

[![커피 한 잔 사주기](https://img.shields.io/badge/☕%20커피%20한%20잔%20사주기-카카오페이-FFCD00?style=for-the-badge)](https://qr.kakaopay.com/Ej7lJCKxa)

3초 안에 적고 한 번 탭해서 끝내는 교대근무자용 할 일 앱입니다. 아이폰 전용(iOS 17 이상)이며 개발 초기 단계입니다.

## 실행

Xcode와 [XcodeGen](https://github.com/yonaskolb/XcodeGen)이 필요합니다.

```sh
xcodegen generate
open onetap.xcodeproj
```

## 변경 내역

### 2026-12-28

- 오늘 화면에서 지난 할 일, 시간순 할 일, 시간 없는 할 일을 한눈에 볼 수 있습니다.
- 동그라미를 눌러 할 일을 끝내고, 맨 아래 "완료 N개"에서 되돌릴 수 있습니다.
- 하루가 새벽 4시에 바뀌어 야간 근무 중 자정이 지나도 목록이 그대로 남습니다.
- 프로젝트를 만들었습니다.
