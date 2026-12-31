import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct StartView: View {
  @Environment(\.colorScheme) private var colorScheme
  private static let lightLogo = wordmark("wordmark-light")
  private static let darkLogo = wordmark("wordmark-dark")

  private static func wordmark(_ name: String) -> NSImage? {
    Bundle.main.url(forResource: name, withExtension: "png").flatMap { NSImage(contentsOf: $0) }
  }
  let choose: () -> Void
  let open: ([URL]) -> Void
  @ObservedObject var updates: AppUpdates
  @State var settings: Bool
  @State private var recents = NSDocumentController.shared.recentDocumentURLs.filter(isMarkdown)
  @State private var dropping = false
  @State private var confirmClear = false
  @State private var invalidDrop = false
  @AppStorage("reader.defaultOffered") private var defaultOffered = false
  @AppStorage(AppUpdates.skippedVersionKey) private var skippedVersion = ""
  @State private var offerDefault = false
  @State private var isDefault = false
  @State private var changingDefault = false
  @State private var defaultFailed = false
  private let markdown = UTType(importedAs: "net.daringfireball.markdown")

  var body: some View {
    HStack(spacing: 0) {
      sidebar
      Divider()
      VStack(alignment: .leading, spacing: 0) {
        HStack {
          Text(settings ? "설정" : "최근 문서")
            .font(.system(size: 22, weight: .bold)).accessibilityAddTraits(.isHeader)
          Spacer()
          if !settings && !recents.isEmpty {
            Menu {
              Button("최근 문서 목록 지우기…") { confirmClear = true }
            } label: {
              Image(systemName: "ellipsis.circle").font(.system(size: 17)).foregroundStyle(.secondary)
            }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            .accessibilityLabel("최근 문서 메뉴")
          }
        }
        .padding(.horizontal, 32).padding(.top, 42).padding(.bottom, 18)
        if settings {
          preferences
        } else if recents.isEmpty {
          Spacer()
          VStack(spacing: 10) {
            Image(systemName: "doc.text").font(.system(size: 42, weight: .light))
              .foregroundStyle(.secondary).padding(.bottom, 6)
            Text("최근 문서가 없습니다").font(.headline)
            Text("Markdown 파일을 열면 여기에 표시됩니다.").foregroundStyle(.secondary)
          }
          .frame(maxWidth: .infinity)
          Spacer()
        } else {
          ScrollView {
            VStack(spacing: 2) {
              ForEach(recents, id: \.self) { url in
                RecentRow(url: url) { open([url]) }
              }
            }
            .padding(.horizontal, 20)
          }
        }
        if !settings {
          Button(action: choose) {
            Label("Markdown 파일을 여기에 놓으세요", systemImage: "arrow.down.doc")
              .font(.system(size: 13, weight: .medium))
              .foregroundStyle(dropping ? Color.accentColor : Color.secondary)
              .frame(maxWidth: .infinity).frame(height: 64)
              .background(Color.primary.opacity(0.018), in: RoundedRectangle(cornerRadius: 12))
              .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.secondary.opacity(0.42), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain).help("Markdown 파일 열기")
          .padding(.horizontal, 30).padding(.top, 16).padding(.bottom, 26)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .background(Color(nsColor: .textBackgroundColor))
    }
    .ignoresSafeArea()
    .overlay {
      if dropping {
        RoundedRectangle(cornerRadius: 16).fill(Color.accentColor.opacity(0.08))
          .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.accentColor, lineWidth: 2))
          .allowsHitTesting(false).padding(5)
      }
    }
    .dropDestination(for: URL.self) { urls, _ in
      let files = urls.filter(isMarkdown)
      guard !files.isEmpty else { invalidDrop = true; return false }
      open(files)
      return true
    } isTargeted: { dropping = $0 }
    .onAppear {
      refreshDefault()
      // Do not offer to register a temporary build or the copy on a mounted DMG.
      guard !settings, !defaultOffered,
        Bundle.main.bundleURL.pathComponents.contains("Applications") else { return }
      defaultOffered = true
      offerDefault = !isDefault
    }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
      refreshDefault()
    }
    .alert("ViewMei를 기본 앱으로 설정할까요?", isPresented: $offerDefault) {
      Button("기본 앱으로 설정", action: makeDefault)
      Button("현재 설정 유지", role: .cancel) {}
    } message: {
      Text("Finder에서 .md와 .markdown 파일을 더블클릭하면 ViewMei로 열립니다. 나중에 설정에서도 선택할 수 있습니다.")
    }
    .alert("기본 앱을 변경하지 못했습니다", isPresented: $defaultFailed) {
      Button("확인", role: .cancel) {}
    } message: {
      Text("Finder에서 Markdown 파일을 선택하고 ⌘I를 누른 뒤 ‘다음으로 열기’에서 ViewMei를 선택하고 ‘모두 변경’을 누르세요.")
    }
    .alert("최근 문서 목록을 지울까요?", isPresented: $confirmClear) {
      Button("취소", role: .cancel) {}
      Button("목록 지우기", role: .destructive) {
        NSDocumentController.shared.clearRecentDocuments(nil)
        recents.removeAll()
      }
    } message: { Text("목록만 비우고 원본 파일은 그대로 둡니다.") }
    .alert("Markdown 파일을 선택하세요", isPresented: $invalidDrop) {
      Button("확인", role: .cancel) {}
    } message: { Text(".md와 .markdown 파일을 열 수 있습니다.") }
  }

  private func refreshDefault() {
    let handler = NSWorkspace.shared.urlForApplication(toOpen: markdown)
    isDefault = handler?.standardizedFileURL == Bundle.main.bundleURL.standardizedFileURL
  }

  private func makeDefault() {
    guard !changingDefault else { return }
    changingDefault = true
    NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpen: markdown) { error in
      DispatchQueue.main.async {
        changingDefault = false
        refreshDefault()
        guard let error = error as NSError? else { return }
        let cause = error.userInfo[NSUnderlyingErrorKey] as? NSError ?? error
        let cancelled = (error.domain == NSCocoaErrorDomain && error.code == NSUserCancelledError)
          || (cause.domain == NSOSStatusErrorDomain && cause.code == userCanceledErr)
        defaultFailed = !cancelled
      }
    }
  }

  private var preferences: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        UpdateSettings(updates: updates)
        Divider()
        HStack {
          Text("Markdown 기본 앱").font(.headline)
          Spacer()
          if isDefault {
            Label("ViewMei", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
          } else {
            Button("ViewMei로 설정", action: makeDefault).disabled(changingDefault)
          }
        }
        Divider()
        ReadingSettings()
        Divider()
        PluginSettings()
      }
      .padding(.horizontal, 32).padding(.bottom, 24).padding(.top, 4)
    }
  }

  private var sidebar: some View {
    VStack(alignment: .leading, spacing: 0) {
      Group {
        if let logo = colorScheme == .dark ? Self.darkLogo : Self.lightLogo {
          Image(nsImage: logo).resizable().interpolation(.high).scaledToFit()
            .accessibilityLabel("ViewMei")
        } else {
          Text("ViewMei").font(.system(size: 24, weight: .bold))
        }
      }
      .frame(width: 154, height: 42)
      .padding(.leading, 7).padding(.top, 50).padding(.bottom, 28)
      Button(action: choose) {
        HStack(spacing: 9) {
          Image(systemName: "folder").frame(width: 18)
          Text("파일 열기").fontWeight(.semibold)
          Spacer()
          Text("⌘O").font(.system(size: 12, weight: .medium)).opacity(0.85)
        }
        .padding(.horizontal, 13).frame(height: 37).foregroundStyle(.white)
        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 10))
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain).padding(.bottom, 16)
      navigation("최근 문서", icon: "clock", selected: !settings) { settings = false }
      Spacer()
      Divider().padding(.bottom, 10)
      navigation("설정", icon: "gearshape", selected: settings) { settings = true }
    }
    .padding(.horizontal, 16).padding(.bottom, 17)
    .frame(width: 216)
    .background(.regularMaterial)
  }

  private func navigation(_ name: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      HStack(spacing: 10) {
        Image(systemName: icon).frame(width: 18)
        Text(name).fontWeight(selected ? .semibold : .regular)
        Spacer()
        if icon == "gearshape" {
          if updates.showsBadge(skipping: skippedVersion) {
            Label("새 버전", systemImage: "arrow.up.circle.fill")
              .font(.caption.weight(.medium)).foregroundStyle(Color.accentColor)
          } else {
            Text("v" + updates.current).font(.caption).foregroundStyle(.secondary)
          }
        }
      }
      .padding(.horizontal, 12).frame(height: 34)
      .background(Color.primary.opacity(selected ? 0.07 : 0), in: RoundedRectangle(cornerRadius: 9))
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
}

private struct RecentRow: View {
  let url: URL
  let action: () -> Void
  @State private var hovering = false

  private var folder: String {
    // In a sandbox NSString may only abbreviate paths inside the app container.
    let path = url.deletingLastPathComponent().path
    let home = "/Users/" + NSUserName()
    if path == home || path.hasPrefix(home + "/") { return "~" + path.dropFirst(home.count) }
    return (path as NSString).abbreviatingWithTildeInPath
  }

  var body: some View {
    Button(action: action) {
      HStack(spacing: 13) {
        Image(systemName: "doc.text").font(.system(size: 23, weight: .regular))
          .foregroundStyle(Color.accentColor)
          .frame(width: 36, height: 40)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 4) {
          Text(url.lastPathComponent).font(.system(size: 14, weight: .medium))
          Text(folder)
            .font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .lineLimit(1).truncationMode(.middle)
        Spacer()
        Image(systemName: "chevron.right").font(.caption.weight(.medium))
          .foregroundStyle(.secondary).opacity(hovering ? 1 : 0)
      }
      .padding(.horizontal, 12).frame(height: 60)
      .background(Color.accentColor.opacity(hovering ? 0.09 : 0), in: RoundedRectangle(cornerRadius: 10))
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain).help(url.path).onHover { hovering = $0 }
  }
}

private struct UpdateSettings: View {
  @ObservedObject var updates: AppUpdates

  private var latest: String {
    if case let .latest(version) = updates.status { return version }
    return "—"
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text("버전 업데이트").font(.headline)
        Spacer()
        Button("업데이트 확인") { Task { await updates.check(interactive: true) } }
          .disabled(updates.status == .checking)
      }
      HStack(spacing: 10) {
        Text("현재 버전").foregroundStyle(.secondary)
        Text(updates.current)
        Divider().frame(height: 13).padding(.horizontal, 4)
        Text("최신 버전").foregroundStyle(.secondary)
        Text(latest)
      }
      .monospacedDigit()
      Group {
        switch updates.status {
        case .idle, .checking:
          HStack {
            ProgressView().controlSize(.small)
            Text("업데이트를 확인하고 있습니다.").foregroundStyle(.secondary)
          }
        case .failed:
          Label("최신 버전을 확인하지 못했습니다. 다시 시도해 주세요.", systemImage: "exclamationmark.circle")
            .foregroundStyle(.secondary)
        case .latest:
          if let url = updates.updateURL {
            HStack {
              Text("새 버전이 있습니다.")
              Link("변경 사항 ↗", destination: url)
              Spacer()
              Button("설치하기…", action: updates.offerInstallation)
                .buttonStyle(.borderedProminent)
            }
          } else if latest != updates.current {
            Text("현재 버전이 공개 버전보다 높습니다.").foregroundStyle(.secondary)
          } else {
            Label {
              Text("최신 앱입니다.")
            } icon: {
              Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            }
          }
        }
      }
      .font(.callout)
      .fixedSize(horizontal: false, vertical: true)
    }
  }
}

private struct PluginSettings: View {
  private static let commands = """
    codex plugin marketplace add PurpleRinn/ViewMei --ref codex-plugin
    codex plugin add viewmei@viewmei
    """
  @State private var copied = false

  var body: some View {
    VStack(alignment: .leading, spacing: 9) {
      HStack {
        Label("Codex 플러그인", systemImage: "puzzlepiece.extension").font(.headline)
        Spacer()
        Button {
          let board = NSPasteboard.general
          board.clearContents()
          copied = board.setString(Self.commands, forType: .string)
          if !copied { NSSound.beep() }
        } label: {
          Label(copied ? "복사됨" : "설치 명령 복사", systemImage: copied ? "checkmark" : "doc.on.doc")
        }
        .task(id: copied) {
          guard copied else { return }
          try? await Task.sleep(for: .seconds(2))
          copied = false
        }
      }
      Text("Codex 대화 옆에서 Markdown 문서를 읽을 수 있습니다.\n터미널에 아래 두 줄을 붙여넣고 실행하세요.")
        .fixedSize(horizontal: false, vertical: true)
      Text(verbatim: Self.commands)
        .font(.system(size: 12, design: .monospaced)).textSelection(.enabled)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading).padding(10)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
      Text("필요한 도구  ·  Codex 데스크톱 앱, Codex CLI, Node.js 24, Git")
        .font(.callout).foregroundStyle(.secondary)
    }
  }
}

private struct ReadingSettings: View {
  @AppStorage("reader.width") private var width = "standard"
  @AppStorage("reader.zoom") private var zoom = 100

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text("문서 보기").font(.headline)
        Spacer()
        Button("기본값으로 복원") {
          width = "standard"
          zoom = 100
        }
        .disabled(width == "standard" && zoom == 100)
      }
      Picker("본문 너비", selection: $width) {
        Text("좁게").tag("narrow")
        Text("기본").tag("standard")
        Text("넓게").tag("wide")
        Text("창에 맞춤").tag("full")
      }.pickerStyle(.segmented)
      HStack {
        Text("글자 배율")
        Spacer()
        Stepper("\(zoom)%", value: $zoom, in: 80...200, step: 10)
      }
      Text("다음에 여는 문서부터 적용됩니다.")
        .font(.callout).foregroundStyle(.secondary)
    }
  }
}
