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

## 다른 Mac에 설치하기 (개인용, unsigned)

App Store에 게시하지 않고 개인적으로 사용할 경우, `dist/FilePortal.app`을 압축해서 다른 Mac으로 옮겨 실행할 수 있습니다.

제약 사항:

- 현재 빌드 산출물은 `arm64` 기준이므로 대상 Mac도 Apple Silicon이어야 합니다.
- 서명하지 않은 앱이므로 다른 Mac에서 첫 실행 시 macOS 보안 경고가 표시될 수 있습니다.

배포용 앱 만들기:

```bash
./script/build_and_run.sh --verify
ditto -c -k --sequesterRsrc --keepParent dist/FilePortal.app FilePortal-unsigned.zip
```

다른 Mac에서 설치:

1. `FilePortal-unsigned.zip`을 복사합니다.
2. 압축을 풀어 `FilePortal.app`을 확인합니다.
3. `FilePortal.app`을 `/Applications`로 옮깁니다.
4. 처음 실행 시 앱 아이콘을 우클릭한 뒤 `열기`를 선택합니다.
5. macOS가 차단하면 `시스템 설정 > 개인정보 보호 및 보안`에서 `그래도 열기`를 선택합니다.

보안 속성 때문에 실행이 계속 막히면 아래 명령을 한 번 실행합니다.

```bash
xattr -dr com.apple.quarantine /Applications/FilePortal.app
```

설정 데이터는 앱 번들 안이 아니라 각 Mac의 로컬 `UserDefaults`에 저장됩니다. 따라서 새 Mac에서는 폴더 등록과 단축키 설정을 다시 해줘야 합니다.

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
