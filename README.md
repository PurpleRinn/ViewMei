<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/wordmark-dark.png">
  <img src="docs/images/wordmark-light.png" width="260" alt="ViewMei">
</picture>

# ViewMei - markdown viewer for mac

ViewMei는 한글과 표가 많은 Markdown 문서를 위한 읽기 전용 뷰어입니다. Mac에서 파일을 열거나 Finder에서 스페이스바로 미리 볼 수 있습니다. Codex에서는 대화 옆에서 에이전트가 작성한 문서를 읽을 수 있습니다.

| [Mac 앱 + Quick Look](#macos-앱과-quick-look) | [Codex 플러그인](#codex-플러그인) | [수동 설치](#zip으로-수동-설치) |
| :---: | :---: | :---: |
| [Apple Silicon용 DMG 다운로드](https://github.com/PurpleRinn/ViewMei/releases/download/v0.1.6/ViewMei-0.1.6-arm64.dmg) | [GitHub에서 설치](#github에서-설치) · [업데이트](#플러그인-업데이트) | [플러그인 ZIP 다운로드](https://github.com/PurpleRinn/ViewMei/releases/download/v0.1.6/ViewMei-Codex-0.1.4.zip) |

![macOS 앱에서 reading.md를 연 실제 화면. 문서 요약과 설명 열이 넓은 데이터베이스 표, 체크리스트가 보입니다.](docs/images/reading.png)

*Mac 앱에서 [예제 문서](fixtures/reading.md)를 기본 배율 100%로 연 화면입니다. 처음에는 목차가 접혀 있습니다.*

## 지원 환경

| 환경 | 여는 방법 | 파일이 바뀌면 |
| --- | --- | --- |
| macOS 앱 | Finder의 **다음으로 열기 → ViewMei**, ⌘O 또는 파일 끌어놓기 | 저장을 감지해 본문을 갱신하고 읽던 위치를 복원합니다. |
| Finder Quick Look | 파일을 선택하고 **스페이스바** | 미리보기를 닫고 다시 열면 최신 내용을 볼 수 있습니다. |
| Codex 플러그인 | 대화에서 로컬 Markdown 파일 링크를 클릭하고 **ViewMei** 선택 | 변경 알림을 받으면 **새로고침** 또는 **나중에**를 선택합니다. |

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
| 창에 맞춤 | 창 크기에 따라 좌우에 각각 16~24px의 여백을 두고 읽기 영역을 채웁니다. |

Mac 앱과 Codex 패널은 마지막으로 선택한 **본문 너비와 배율**을 각각 기억합니다. 다음에 다른 문서를 열어도 같은 설정이 적용됩니다. 목차와 검색창은 새 문서에서 닫힌 상태로 시작합니다. Codex가 로컬 저장소 사용을 제한하는 경우 설정은 현재 패널에서만 유지됩니다.

## macOS 앱과 Quick Look

**macOS 14 이상 · Apple Silicon · v0.1.6 사전 릴리즈**

1. [GitHub Releases](https://github.com/PurpleRinn/ViewMei/releases/tag/v0.1.6)에서 `ViewMei-0.1.6-arm64.dmg`를 내려받습니다.
2. DMG를 열고 **ViewMei.app**을 **Applications** 폴더로 끌어다 놓습니다.
3. 응용 프로그램에서 ViewMei를 실행하고 기본 앱 여부를 선택한 뒤 ⌘O로 `.md` 또는 `.markdown` 파일을 엽니다.

> 이 버전은 Apple Developer ID 서명과 공증을 거치지 않아 macOS가 실행을 차단할 수 있습니다. [소스에서 직접 빌드](#소스에서-mac-앱-빌드)할 수도 있습니다.

Quick Look 확장은 앱에 포함되어 있습니다. 앱을 종료한 상태에서도 Finder에서 파일을 선택하고 스페이스바를 누르면 본문을 볼 수 있습니다. 다른 화면이 나온다면 시스템 설정에서 **Quick Look**을 검색해 확장의 활성화 상태를 확인하세요. 목차와 검색은 앱이나 Codex에서 사용합니다.

### 시작 화면과 기본 앱 설정

![ViewMei 시작 화면. 왼쪽에 파일 열기와 설정이 있고, 오른쪽에 최근 문서 목록과 파일을 끌어놓는 영역이 있습니다.](docs/images/start.png)

앱만 실행하면 시작 화면이 열립니다. **파일 열기**(⌘O)를 누르거나, 최근 문서를 선택하거나, Markdown 파일을 창에 끌어놓으세요. 문서를 읽다가 ⌘N을 누르면 시작 화면으로 돌아갈 수 있습니다.

응용 프로그램 폴더에 설치하고 처음 시작 화면을 열면 Markdown 기본 앱을 선택할 수 있습니다. **기본 앱으로 설정**을 선택하면 Finder에서 `.md`와 `.markdown` 파일을 더블클릭할 때 바로 문서가 열립니다. 이미 ViewMei가 기본 앱이면 다시 묻지 않습니다.

**현재 설정 유지**를 선택해도 나중에 **설정**(⌘,)에서 **Markdown 기본 앱 → ViewMei로 설정**을 누를 수 있습니다. 여기서 새로 여는 문서의 본문 너비와 글자 배율도 조절할 수 있습니다.

### Mac 앱 업데이트

ViewMei는 앱을 실행할 때 한 번만 GitHub에서 최신 Mac 버전을 확인합니다. 새 버전이 있으면 시작 화면 왼쪽 **설정** 옆에 **새 버전**이 표시됩니다. 문서를 읽는 중에는 팝업이 뜨지 않습니다.

**설정 → 버전 업데이트**에서 현재 버전과 최신 버전을 비교할 수 있습니다. 두 버전이 같으면 **최신 앱입니다.**가 표시됩니다. 인터넷 연결이 끊겼다면 다시 연결한 뒤 **업데이트 확인**을 누르세요.

![ViewMei 설정 화면. 현재 버전과 최신 버전이 모두 0.1.5이고, 업데이트 확인 버튼 아래에 기본 앱, 문서 보기, Codex 플러그인 설정이 있습니다.](docs/images/settings.png)

**v0.1.6부터** 새 버전이 있을 때 **업데이트 확인** 또는 **설치하기…**를 누르면 현재 버전과 설치할 버전이 표시됩니다.

- **업데이트 설치**를 선택하면 앱이 업데이트 파일을 내려받아 서명을 확인합니다. 준비가 끝나면 **설치 & 재실행**을 누르세요.
- **이 버전 건너뛰기**를 선택하면 다음 실행부터 해당 버전의 알림이 표시되지 않습니다. 같은 버전도 **설정 → 버전 업데이트 → 설치하기…**에서 다시 설치할 수 있습니다. 더 새 버전이 나오면 다시 알려드립니다.

**v0.1.5 이하**에서는 [v0.1.6 DMG](https://github.com/PurpleRinn/ViewMei/releases/download/v0.1.6/ViewMei-0.1.6-arm64.dmg)를 내려받아 ViewMei를 종료한 뒤 기존 앱을 교체해 주세요. Codex 플러그인은 [별도로 업데이트](#플러그인-업데이트)합니다.

## Codex 플러그인

Codex 대화 옆에서 Markdown 문서를 읽으려면 플러그인만 설치하세요. 플러그인 목록에서 주황색 책 아이콘이 있는 **ViewMei**를 찾으세요. Mac 앱과 독립적으로 작동합니다. [배포 브랜치](https://github.com/PurpleRinn/ViewMei/tree/codex-plugin)에 빌드된 파일이 있어 사용자가 소스를 내려받아 빌드하거나 npm 패키지를 설치할 필요가 없습니다.

**준비물**은 파일 뷰어를 지원하는 Codex 데스크톱 앱, Codex CLI, Node.js 24입니다. GitHub에서 설치할 때는 Git도 필요합니다. 터미널에서 `codex --version`, `node --version`, `git --version`으로 확인하세요. Codex가 `node`를 실행할 수 있도록 PATH에 등록되어 있어야 합니다.

### GitHub에서 설치

Mac 앱을 사용 중이라면 [설정 화면](#mac-앱-업데이트)에서 **Codex 플러그인 → 설치 명령 복사**를 누르세요. 아래 두 줄이 함께 복사됩니다. 터미널에 붙여넣고 실행하면 설치됩니다.

macOS 터미널과 Windows PowerShell에서 같은 명령을 사용합니다. Windows에서는 아직 실제 패널 동작을 검증하지 않았습니다.

```sh
codex plugin marketplace add PurpleRinn/ViewMei --ref codex-plugin
codex plugin add viewmei@viewmei
```

처음 설치하면 [Codex에서 파일 열기](#대화-옆에서-열고-기본-뷰어로-지정하기)로 이동하세요.

**기존 소스 빌드 사용자**는 위 명령이 성공한 뒤 아래 두 줄을 한 번만 실행해 이전 `viewmei-local` 등록을 정리하세요. 기존에 기본 뷰어로 지정했다면 첫 문서에서 ViewMei를 다시 선택해야 할 수 있습니다.

```sh
codex plugin remove viewmei@viewmei-local
codex plugin marketplace remove viewmei-local
```

### 플러그인 업데이트

GitHub 방식으로 설치했다면 아래 명령으로 배포 브랜치의 최신 내용을 가져와 플러그인에 적용합니다. Mac 앱의 DMG는 별도로 업데이트합니다.

```sh
codex plugin marketplace upgrade viewmei
codex plugin add viewmei@viewmei
```

열려 있던 문서 탭을 닫고 다시 여세요. 이전 버전이 계속 보이면 Codex를 완전히 종료하고 다시 실행하세요.

### ZIP으로 수동 설치

Git을 사용하기 어려울 때는 [ViewMei-Codex-0.1.4.zip](https://github.com/PurpleRinn/ViewMei/releases/download/v0.1.6/ViewMei-Codex-0.1.4.zip)을 내려받습니다. GitHub 설치와 ZIP 설치 중 하나만 사용하세요.

1. ZIP을 유지할 폴더에 풉니다. 숨김 폴더인 `.agents`와 `plugins`가 함께 있는 최상위 폴더에서 터미널이나 PowerShell을 엽니다.
2. 아래 명령으로 해당 폴더를 로컬 마켓플레이스로 등록하고 설치합니다.

```sh
codex plugin marketplace add .
codex plugin add viewmei@viewmei
```

설치 후에도 압축을 푼 폴더를 유지하세요. 업데이트할 때는 [릴리즈](https://github.com/PurpleRinn/ViewMei/releases)에서 새 플러그인 ZIP을 받아 같은 경로의 내용을 교체한 뒤 `codex plugin add viewmei@viewmei`를 실행하세요.

### 대화 옆에서 열고 기본 뷰어로 지정하기

1. Codex 대화에서 로컬 `.md` 파일 링크를 클릭합니다. 예제를 보려면 ViewMei 저장소에서 **“fixtures/reading.md 파일을 링크로 보여줘”**라고 요청하세요.
2. 내장 뷰어가 열리면 패널 상단의 **열기 ▾** 메뉴에서 **Open in ChatGPT → ViewMei**를 선택합니다. **다른 앱에서 열기**는 외부 앱을 실행합니다.
3. `.md` 파일 열기 권한을 물으면 **항상 허용**을 선택합니다. 운영체제의 기본 앱 설정은 바뀌지 않습니다.

목록에 ViewMei가 없다면 Codex를 완전히 종료하고 다시 실행한 뒤 문서 링크를 다시 여세요. 메뉴 이름과 기본 선택 유지 여부는 Codex 버전에 따라 달라질 수 있습니다.

### 에이전트가 파일을 수정했을 때

Codex가 변경 이벤트를 보내면 패널에 **파일이 변경되었습니다**가 표시됩니다. **새로고침**을 누르면 수정본을 읽고, **나중에**를 누르면 현재 본문을 유지합니다. 변경 알림을 지원하지 않는 환경에서도 도구 막대의 **↻** 버튼으로 다시 읽을 수 있습니다.

## 읽기 도구

| 동작 | Mac 단축키 |
| --- | --- |
| 시작 화면 열기 | ⌘N |
| 파일 열기 | ⌘O |
| 설정 열기 | ⌘, |
| 목차 열기 또는 닫기 | ⌘⌥S |
| 문서에서 찾기 | ⌘F |
| 다음 / 이전 검색 결과 | ⌘G / ⇧⌘G 또는 Enter / ⇧Enter |
| 확대 / 축소 / 100%로 복원 | ⌘+ / ⌘− / ⌘0 |
| 파일 다시 읽기 | ⌘R |

배율은 80~200%입니다. Codex에서 단축키를 먼저 처리하면 패널의 도구 막대를 사용하세요.

## 지원 범위

- UTF-8 Markdown 파일을 최대 20 MiB까지 읽습니다. 원문 HTML을 실행하거나 원격 이미지를 자동으로 불러오지 않습니다.
- 앱과 Quick Look에서는 접근 권한이 있는 같은 폴더와 하위 폴더의 PNG, JPEG, GIF, WebP를 합계 12 MiB까지 표시합니다. Codex에서는 이미지 대체 텍스트를 표시합니다.
- 체크리스트의 완료 상태는 읽기 전용입니다. ViewMei는 원본 문서를 수정하지 않습니다.

## 소스에서 Mac 앱 빌드

Xcode, Node.js 24, npm, Python 3이 설치된 Mac에서 [소스 코드](https://github.com/PurpleRinn/ViewMei/archive/refs/heads/main.zip)를 내려받습니다. 압축을 풀고 터미널에서 해당 폴더로 이동한 뒤 실행하세요.

```sh
npm ci --ignore-scripts --no-audit --no-fund
npm run build
```

첫 빌드 때 [Sparkle](https://github.com/sparkle-project/Sparkle) 업데이트 프레임워크를 내려받고 SHA-256을 확인합니다. `build/ViewMei.app`을 응용 프로그램 폴더로 옮겨 실행합니다. Quick Look 확장이 앱에 포함됩니다.
