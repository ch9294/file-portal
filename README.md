# File Portal

File Portal은 자주 첨부하는 파일을 Finder에서 매번 찾지 않고 바로 드래그할 수 있게 해주는 macOS 메뉴바 유틸리티입니다.

사용자가 글로벌 단축키를 누르면 마우스 포인터 근처에 HUD가 열리고, 미리 등록한 폴더 안의 파일 목록이 표시됩니다. 여기서 파일을 바로 Safari, Chrome 같은 브라우저 업로드 영역으로 드래그할 수 있습니다.

## 현재 MVP 기능

- macOS 네이티브 SwiftUI/AppKit 메뉴바 앱
- 글로벌 단축키: `⌥⌘G`
- 폴더 추가, 삭제, 순서 변경
- 등록한 폴더들을 재귀적으로 스캔하여 파일 인덱싱
- 마우스 포인터 근처에 HUD 표시
- HUD 파일 행에서 `file://` URL 기반 드래그앤드롭 지원
- 설정 창에서 폴더 상태 표시

## 프로젝트 구조

- `Sources/FilePortal`: 앱 진입점, 메뉴바 앱, 설정 창, HUD 패널 연동
- `Sources/FilePortalKit`: 모델, 폴더 저장소, 파일 인덱싱, HUD 위치 계산 로직
- `Sources/FilePortalUI`: HUD SwiftUI 뷰와 hosting controller
- `Sources/FilePortalChecks`: 핵심 로직과 HUD 호스팅 회귀 검증 실행 타깃
- `script/build_and_run.sh`: 앱 빌드, 번들 생성, 실행 스크립트

## 요구 사항

- macOS 14 이상
- Xcode 설치 및 활성 developer directory 설정
- Swift 6.2 툴체인

`xcodebuild`가 잡히지 않으면 먼저 아래를 실행합니다.

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
```

## 실행

앱 실행:

```bash
./script/build_and_run.sh
```

실행 검증:

```bash
./script/build_and_run.sh --verify
```

## 검증

핵심 회귀 검증:

```bash
swift run FilePortalChecks
```

앱 빌드만 수행:

```bash
swift build --product FilePortal
```

## 사용 방법

1. 앱을 실행합니다.
2. 메뉴바 아이콘에서 `Settings…`를 엽니다.
3. 자주 첨부하는 파일이 들어 있는 폴더를 하나 이상 추가합니다.
4. `⌥⌘G`를 눌러 마우스 포인터 근처에 HUD를 엽니다.
5. HUD의 파일 행을 브라우저 업로드 영역으로 드래그합니다.

## 참고

- 현재 버전은 로컬 실행 또는 직접 배포를 가정하며, Mac App Store 샌드박스는 아직 대응하지 않습니다.
- 실시간 파일 시스템 감시는 아직 포함되어 있지 않습니다.
- 검색, 미리보기, 태그, 핀 고정 기능은 아직 포함되어 있지 않습니다.
