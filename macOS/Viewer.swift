import AppKit
import UniformTypeIdentifiers
import WebKit

final class ReaderView: WKWebView {
  var receive: ((URL) -> Void)?
  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    dragFile(sender) == nil ? [] : .copy
  }
  private func dragFile(_ sender: NSDraggingInfo) -> URL? {
    guard
      let urls = sender.draggingPasteboard.readObjects(
        forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]
    else { return nil }
    return urls.first(where: { ["md", "markdown"].contains($0.pathExtension.lowercased()) })
  }
  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    guard let file = dragFile(sender) else { return false }
    receive?(file)
    return true
  }
  override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
    draggingEntered(sender)
  }
}
final class MessageProxy: NSObject, WKScriptMessageHandler {
  weak var target: Viewer?
  func userContentController(
    _ userContentController: WKUserContentController, didReceive message: WKScriptMessage
  ) {
    guard message.frameInfo.isMainFrame else { return }
    if let msg = message.body as? String {
      target?.receive(msg)
    } else if let change = message.body as? [String: Any] {
      target?.savePreference(change)
    }
  }
}
final class Viewer: NSObject, NSWindowDelegate, WKNavigationDelegate {
  let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 1000, height: 850),
    styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
  let web: ReaderView
  let file: URL
  private let queue = DispatchQueue(label: "viewmei.render", qos: .userInitiated)
  private let renderer: Renderer
  private let defaults: UserDefaults
  private var watcher: Watcher?
  private var generation = 0
  private var ready = false
  private var recovered = false
  private var waiting: Result<String, Error>?
  private var lastHTML: String?
  private var scoped = false
  var didClose: (() -> Void)?
  init(file: URL, bundle: Bundle = .main, defaults: UserDefaults = .standard) {
    self.file = file
    self.defaults = defaults
    renderer = Renderer(bundle: bundle)
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    let proxy = MessageProxy()
    config.userContentController.add(proxy, name: "viewer")
    web = ReaderView(frame: NSRect(x: 0, y: 0, width: 980, height: 780), configuration: config)
    super.init()
    scoped = file.startAccessingSecurityScopedResource()
    proxy.target = self
    window.title = file.lastPathComponent
    window.representedURL = file
    window.setContentSize(
      NSSize(
        width: min(1000, NSScreen.main?.visibleFrame.width ?? 1000),
        height: min(850, (NSScreen.main?.visibleFrame.height ?? 900) - 60)))
    window.minSize = NSSize(width: 320, height: 240)
    window.isReleasedWhenClosed = false
    if let container = window.contentView {
      web.frame = container.bounds
      web.autoresizingMask = [.width, .height]
      container.addSubview(web)
    }
    window.delegate = self
    window.center()
    web.registerForDraggedTypes([.fileURL])
    web.navigationDelegate = self
    watch()
    reload()
    if let url = bundle.url(forResource: "reader", withExtension: "html"),
      let shell = try? String(contentsOf: url, encoding: .utf8)
    {
      web.loadHTMLString(shell, baseURL: nil)
    }
  }
  func watch() {
    watcher = Watcher(file) { [weak self] in self?.reload() }
  }
  func reload() {
    generation += 1
    let job = generation
    queue.async { [weak self, renderer, file] in
      let res = autoreleasepool { Result { try renderer.render(file) } }
      DispatchQueue.main.async { [weak self] in
        guard let self, self.generation == job else { return }
        self.waiting = res
        self.flush()
      }
    }
  }
  func flush() {
    guard ready, let result = waiting else { return }
    waiting = nil
    switch result {
    case .success(let html):
      if html != lastHTML {
        lastHTML = html
        web.callAsyncJavaScript(
          "window.reader.display(html)", arguments: ["html": html], in: nil, in: .page,
          completionHandler: nil)
      } else {
        web.evaluateJavaScript("reader.message()")
      }
    case .failure(let error):
      let msg = (error as? DocumentError)?.errorDescription ?? "파일을 읽을 수 없습니다. 위치와 접근 권한을 확인하세요."
      web.callAsyncJavaScript(
        "window.reader.message(msg)", arguments: ["msg": msg], in: nil, in: .page,
        completionHandler: nil)
    }
  }
  func savePreference(_ change: [String: Any]) {
    if let width = change["width"] as? String,
      ["narrow", "standard", "wide", "full"].contains(width)
    {
      defaults.set(width, forKey: "reader.width")
    }
    if let zoom = change["zoom"] as? Int, (80...200).contains(zoom), zoom % 10 == 0 {
      defaults.set(zoom, forKey: "reader.zoom")
    }
  }
  func receive(_ cmd: String) {
    switch cmd {
    case "ready":
      web.callAsyncJavaScript(
        "window.reader.restorePreferences({width, zoom})",
        arguments: ["width": defaults.string(forKey: "reader.width") ?? "standard",
                    "zoom": defaults.integer(forKey: "reader.zoom")],
        in: nil, in: .page, completionHandler: nil)
      ready = true
      flush()
    case "reload":
      watcher?.attach()
      reload()
    default:
      if let link = URL(string: cmd), ["https", "http"].contains(link.scheme?.lowercased() ?? "") {
        NSWorkspace.shared.open(link)
      }
    }
  }
  func command(_ key: String) {
    web.callAsyncJavaScript(
      "window.reader.action(key)", arguments: ["key": key], in: nil, in: .page,
      completionHandler: nil)
  }
  func webView(
    _ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    let url = navigationAction.request.url
    let local = url == nil || url?.scheme == "about" || url?.scheme == "applewebdata"
    decisionHandler(local && navigationAction.navigationType == .other ? .allow : .cancel)
  }
  func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
    if recovered {
      let alert = NSAlert()
      alert.messageText = "문서 표시 엔진을 시작할 수 없습니다."
      alert.informativeText = "ViewMei를 종료하고 다시 실행해 주세요."
      alert.beginSheetModal(for: window)
      return
    }
    recovered = true
    ready = false
    lastHTML = nil
    if let url = renderer.bundle.url(forResource: "reader", withExtension: "html"),
      let shell = try? String(contentsOf: url, encoding: .utf8)
    {
      web.loadHTMLString(shell, baseURL: nil)
      reload()
    }
  }
  func windowWillClose(_ notification: Notification) {
    watcher = nil
    generation += 1
    if scoped { file.stopAccessingSecurityScopedResource() }
    didClose?()
  }
}
