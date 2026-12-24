# ViewMei - markdown viewer for mac

한글과 표가 많은 Markdown 문서를 읽기 위한 뷰어입니다. **독립 앱과 Finder Quick Look은 macOS 전용**입니다. **Codex 플러그인은 macOS와 Windows**에서 같은 소스로 설치하며, 대화 옆에서 에이전트가 작성한 문서를 읽을 수 있습니다.

| [Mac 앱 + Quick Look](#macos-앱과-quick-look) | [Codex · macOS](#macos-터미널) | [Codex · Windows](#windows-powershell) |
| :---: | :---: | :---: |
| [DMG 다운로드](https://github.com/PurpleRinn/ViewMei/releases/download/v0.1.2/ViewMei-0.1.2-arm64.dmg) | 터미널에서 설치 | PowerShell에서 설치 · 실기 검증 전 |

![macOS 앱에서 reading.md를 연 실제 화면. 문서 요약과 설명 열이 넓은 데이터베이스 표, 체크리스트가 보입니다.](docs/images/reading.png)

*설치한 앱에서 [읽기 테스트](fixtures/reading.md)를 기본 배율 100%로 연 화면입니다. 처음에는 목차가 접혀 있습니다.*

## 지원 환경

| 환경 | 여는 방법 | 파일이 바뀌면 |
| --- | --- | --- |
| macOS 앱 | Finder의 **다음으로 열기 → ViewMei**, ⌘O 또는 파일 끌어놓기 | 저장을 감지해 본문을 갱신하고 읽던 위치를 복원합니다. |
| Finder Quick Look | 파일을 선택하고 **스페이스바** | 미리보기를 닫고 다시 열면 최신 내용을 볼 수 있습니다. |
| Codex 플러그인 (macOS · Windows) | 대화에서 로컬 Markdown 파일 링크를 클릭하고 **ViewMei** 선택 | 변경 알림을 받으면 **새로고침** 또는 **나중에**를 선택합니다. |

세 환경에서 같은 렌더러를 사용합니다. 원본을 수정하지 않으며 체크박스도 읽기 전용입니다.

- 표는 내용에 따라 열 너비를 배분합니다. 화면보다 넓은 표는 표 안에서만 좌우로 스크롤합니다.
- 문서 상단의 YAML 정보는 제목 아래에 접어 두고, `[!summary]`와 `[!info]`는 제목과 본문이 구분된 안내 상자로 표시합니다.
- Pretendard가 설치되어 있으면 우선 사용하고, 없으면 Apple SD Gothic Neo 등 시스템 글꼴을 사용합니다.

## 자동 목차와 본문 너비

왼쪽 위 **목차** 버튼을 누르면 Markdown 제목에서 자동으로 만든 목차가 펼쳐집니다. 제목을 클릭하면 해당 단락으로 이동하고, 스크롤하면 현재 읽는 단락이 목차에 표시됩니다.

![목차를 펼친 화면. 데이터베이스 명세 아래에 회원 정보가 들여쓰기 되고, 오른쪽에는 제목과 너비가 맞는 표가 보입니다.](docs/images/reading-toc.png)

Mac 앱과 Codex 패널에서 배율 옆 **↔ 기본 ▾**을 눌러 본문 너비를 바꿀 수 있습니다. 좁은 패널에서는 너비 아이콘만 표시됩니다. 글자 크기를 유지하면서 제목, 본문, 표, 코드 블록의 너비를 함께 조절합니다.

| 너비 | 표시 방식 |
| --- | --- |
| 좁게 | 최대 600px로 긴 글의 한 줄 길이를 줄입니다. |
| 기본 | 최대 760px로 표시합니다. |
| 넓게 | 최대 1,040px로 표와 코드에 더 많은 공간을 줍니다. |
| 창에 맞춤 | 좌우 8px씩만 남기고 읽기 영역을 채웁니다. |

## macOS 앱과 Quick Look

**macOS 14 이상 · Apple Silicon · v0.1.2 테스트 빌드**

1. [GitHub Releases](https://github.com/PurpleRinn/ViewMei/releases/tag/v0.1.2)에서 `ViewMei-0.1.2-arm64.dmg`를 내려받습니다.
2. DMG를 열고 **ViewMei.app**을 **Applications** 폴더로 끌어다 놓습니다.
3. 응용 프로그램에서 ViewMei를 한 번 실행한 뒤 ⌘O로 `.md` 또는 `.markdown` 파일을 엽니다.

> 이 빌드는 로컬 서명만 적용했으며 Apple Developer ID 서명과 공증을 거치지 않았습니다. macOS가 다운로드한 앱의 실행을 차단할 수 있습니다. 이 경우 아래 [소스 빌드](#소스-빌드와-테스트) 방법을 사용할 수 있습니다.

Quick Look 확장은 앱에 포함되어 있습니다. 앱을 종료한 상태에서도 Finder에서 파일을 선택하고 스페이스바를 누르면 본문을 볼 수 있습니다. 다른 화면이 나온다면 시스템 설정에서 **Quick Look**을 검색해 확장의 활성화 상태를 확인하세요. 목차와 검색은 앱이나 Codex에서 사용합니다.

## Codex 플러그인

Codex 오른쪽 패널에서 문서를 읽으려면 플러그인만 설치하면 됩니다. 두 운영체제 모두 파일 뷰어를 지원하는 Codex 데스크톱 앱, Codex CLI, Git, Node.js 24와 npm이 필요합니다.

| [macOS 터미널](#macos-터미널) | [Windows PowerShell](#windows-powershell) |
| :---: | :---: |

사용할 컴퓨터에서 해당 운영체제의 명령만 실행하세요. 빌드할 때 그 컴퓨터의 Node.js 경로가 플러그인 설정에 기록됩니다. 이미 소스를 받았다면 저장소 폴더에서 앞의 두 줄을 건너뛰세요.

### macOS 터미널

```sh
git clone https://github.com/PurpleRinn/ViewMei.git
cd ViewMei
npm ci --ignore-scripts --no-audit --no-fund
npm run bundle
codex plugin marketplace add "$PWD/build/marketplace"
codex plugin add viewmei@viewmei-local
```

[설치 후 Codex에서 열기](#대화-옆에서-열고-기본-뷰어로-지정하기)

### Windows PowerShell

> Windows에서의 설치와 오른쪽 패널 동작은 아직 실기 검증 전입니다. Windows용 Node.js와 Codex CLI를 설치한 뒤 PowerShell에서 실행하세요.

```powershell
git clone https://github.com/PurpleRinn/ViewMei.git
Set-Location ViewMei
npm.cmd ci --ignore-scripts --no-audit --no-fund
npm.cmd run bundle
$marketplace = (Resolve-Path -LiteralPath '.\build\marketplace').Path
codex plugin marketplace add "$marketplace"
codex plugin add viewmei@viewmei-local
```

### 대화 옆에서 열고 기본 뷰어로 지정하기

1. Codex에서 이 저장소를 연 뒤 대화에 **“fixtures/reading.md 파일을 클릭할 수 있는 링크로 보여줘”**라고 요청합니다.
2. 답변의 로컬 파일 링크를 클릭합니다. 내장 뷰어가 열리면 패널 상단의 **열기 ▾** 메뉴에서 **Open in ChatGPT → ViewMei**를 선택합니다. **다른 앱에서 열기**는 외부 앱을 실행합니다.
3. `.md` 파일 열기 권한을 묻는 경우 **항상 허용**을 선택합니다. 다른 Markdown 파일 링크를 열어 선택이 유지되는지 확인합니다. 운영체제의 기본 앱 설정은 바뀌지 않습니다.
4. **목차**에서 **회원 정보**를 선택하거나 돋보기를 눌러 **회원**을 찾아보세요. 예제 문서에는 검색 결과가 네 개 있습니다.

목록에 ViewMei가 없다면 Codex를 완전히 종료하고 다시 실행한 뒤 문서 링크를 다시 여세요. 메뉴 이름과 기본 선택 유지 여부는 Codex 버전에 따라 달라질 수 있습니다.

로컬 마켓플레이스가 `build/marketplace` 폴더를 참조하므로 설치 후에도 보관하세요. 저장소를 옮기면 새 위치에서 플러그인을 다시 빌드하고 등록하세요.

### 에이전트가 파일을 수정했을 때

Codex가 변경 이벤트를 보내면 패널에 **파일이 변경되었습니다**가 표시됩니다. **새로고침**을 누르면 수정본을 읽고, **나중에**를 누르면 현재 본문을 유지합니다. 변경 알림을 지원하지 않는 환경에서도 도구 막대의 **↻** 버튼으로 다시 읽을 수 있습니다.

## 읽기 도구

| 동작 | Mac 단축키 |
| --- | --- |
| 목차 열기 또는 닫기 | ⌘⌥S |
| 문서에서 찾기 | ⌘F |
| 다음 / 이전 검색 결과 | ⌘G / ⇧⌘G 또는 Enter / ⇧Enter |
| 확대 / 축소 / 100%로 복원 | ⌘+ / ⌘− / ⌘0 |
| 파일 다시 읽기 | ⌘R |

배율은 80~200%입니다. Codex에서 단축키를 먼저 처리하면 패널의 도구 막대를 사용하세요.

## 지원 범위

- UTF-8 Markdown 파일을 최대 20 MiB까지 읽습니다. 원문 HTML을 실행하거나 원격 이미지를 자동으로 불러오지 않습니다.
- 앱과 Quick Look에서는 접근 권한이 있는 같은 폴더와 하위 폴더의 PNG, JPEG, GIF, WebP를 합계 12 MiB까지 표시합니다. Codex에서는 이미지 대체 텍스트를 표시합니다.
- 앱은 macOS 파일 이벤트를 받아 변경을 감지합니다. Codex 플러그인은 호스트가 제공하는 파일 리소스를 읽습니다.

## 소스 빌드와 테스트

전체 Xcode, Node.js 24, npm, Python 3이 설치된 Mac에서 저장소 루트로 이동합니다.

```sh
npm ci --ignore-scripts --no-audit --no-fund
npm test
npm run dmg
npm run test:mac
```

- `npm test`는 타입 검사, 렌더러, 대용량 문서, MCP 서버 연결을 검증합니다.
- `npm run build`는 현재 Mac 아키텍처에 맞는 앱과 Quick Look 확장, Codex 플러그인을 `build/`에 만듭니다. `npm run dmg`는 이 빌드에 이어 디스크 이미지를 생성하고 검증합니다.
- `npm run test:mac`은 화면 세션에서 WebKit과 파일 변경 감지를 검사하고 모의 호스트에서 Codex 패널의 알림 동작을 확인합니다.
- 로컬에서 앱과 플러그인을 함께 설치하려면 앱을 종료하고 `bash scripts/install.sh`를 실행하세요. 앱은 `~/Applications`에 설치됩니다.

[개발 계획](VIEWER-PLAN.md) · [설치 검증과 개선점](QA.md)
