import AppKit
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate {
  var documents = [URL: Viewer]()
  var panel: NSOpenPanel?
  var cascade = NSPoint.zero
  func applicationWillFinishLaunching(_ notification: Notification) {
    let bar = NSMenu()
    NSApp.mainMenu = bar
    func menu(_ name: String) -> NSMenu {
      let m = NSMenu(title: name)
      let item = NSMenuItem()
      bar.addItem(item)
      item.submenu = m
      return m
    }
    let app = menu("ViewMei")
    app.addItem(
      withTitle: "ViewMei에 관하여", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
      keyEquivalent: "")
    app.addItem(.separator())
    app.addItem(
      withTitle: "ViewMei 가리기", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
    app.addItem(
      withTitle: "ViewMei 종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    let files = menu("파일")
    files.addItem(withTitle: "열기…", action: #selector(choose), keyEquivalent: "o").target = self
    files.addItem(withTitle: "닫기", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    let edit = menu("편집")
    edit.addItem(withTitle: "복사", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
    edit.addItem(withTitle: "붙여넣기", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
    edit.addItem(withTitle: "모두 선택", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
    let view = menu("보기")
    func action(
      _ menu: NSMenu, _ title: String, _ name: String, _ key: String,
      _ flags: NSEvent.ModifierFlags = .command
    ) {
      let item = menu.addItem(withTitle: title, action: #selector(run(_:)), keyEquivalent: key)
      item.target = self
      item.keyEquivalentModifierMask = flags
      item.representedObject = name
    }
    action(edit, "찾기…", "focusFind", "f")
    action(edit, "다음 찾기", "next", "g")
    action(edit, "이전 찾기", "prev", "g", [.command, .shift])
    action(view, "목차 보기 또는 가리기", "index", "s", [.command, .option])
    action(view, "확대", "plus", "=")
    action(view, "축소", "minus", "-")
    action(view, "실제 크기", "reset", "0")
    action(view, "새로고침", "reload", "r")
    let windows = menu("윈도우")
    NSApp.windowsMenu = windows
    windows.addItem(
      withTitle: "최소화", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
  }
  @objc func run(_ sender: NSMenuItem) {
    if let key = sender.representedObject as? String {
      documents.values.first { $0.window.isKeyWindow }?.command(key)
    }
  }
  func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool {
    choose()
    return false
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    if !flag { choose() }
    return true
  }
  func application(_ application: NSApplication, open urls: [URL]) {
    panel?.cancel(nil)
    urls.forEach(open)
  }
  @objc func choose() {
    guard panel == nil else { return }
    let picker = NSOpenPanel()
    panel = picker
    picker.allowedContentTypes = ["md", "markdown"].compactMap { UTType(filenameExtension: $0) }
    picker.allowsMultipleSelection = true
    picker.begin { [weak self] response in
      self?.panel = nil
      if response == .OK {
        picker.urls.forEach { self?.open($0) }
      } else if self?.documents.isEmpty == true && response == .cancel {
        NSApp.deactivate()
      }
    }
  }
  func open(_ url: URL) {
    guard url.isFileURL, ["md", "markdown"].contains(url.pathExtension.lowercased()) else { return }
    let key = url.standardizedFileURL
    if let existing = documents[key] {
      existing.window.makeKeyAndOrderFront(nil)
      return
    }
    let v = Viewer(file: url)
    documents[key] = v
    v.didClose = { [weak self] in self?.documents[key] = nil }
    v.web.receive = { [weak self] in self?.open($0) }
    if documents.count > 1 {
      cascade = v.window.cascadeTopLeft(from: cascade)
    } else {
      cascade = NSPoint(x: v.window.frame.minX + 20, y: v.window.frame.maxY - 20)
    }
    v.window.makeKeyAndOrderFront(nil)
    NSDocumentController.shared.noteNewRecentDocumentURL(url)
  }
}
let app = NSApplication.shared
let owner = AppDelegate()
app.delegate = owner
app.setActivationPolicy(.regular)
app.run()
