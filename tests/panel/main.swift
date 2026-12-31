import AppKit
import WebKit

let app = NSApplication.shared
let config = WKWebViewConfiguration()
config.websiteDataStore = .nonPersistent()
let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 500, height: 700), configuration: config)
let window = NSWindow(
  contentRect: web.frame, styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = web
window.orderFront(nil)
let html = try String(contentsOfFile: "tests/panel.html", encoding: .utf8)
let panel = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
let escaped = String(decoding: try JSONEncoder().encode(panel), as: UTF8.self).replacingOccurrences(
  of: "<", with: "\\u003C")
web.loadHTMLString(html.replacingOccurrences(of: "__PANEL__", with: escaped),
  baseURL: URL(string: "https://viewmei.test/"))
let steps: [(String, String, String)] = [
  (
    """
    (() => {
      const logo = d.querySelector('header .viewmei-icon')
      return logo?.naturalWidth === 128 && logo.offsetWidth === 26 && logo.alt === 'ViewMei'
        ? 'logo' : 'missing'
    })()
    """, "logo", "panel.width = '320'"
  ),
  (
    """
    (() => {
      const header = d.querySelector('header')
      return !header.querySelector('.viewmei-icon').offsetWidth && header.scrollWidth <= header.clientWidth
        ? 'compact header' : 'overflow'
    })()
    """, "compact header", "panel.width = '400'"
  ),
  ("d.querySelector('h1')?.innerText", "첫 문서", "d.querySelector('table').style.minWidth='900px'"),
  (
    """
    (() => {
      const main = d.querySelector('main'), box = d.querySelector('.table')
      const heading = d.querySelector('h1').getBoundingClientRect(), table = box.getBoundingClientRect()
      return main.scrollWidth === main.clientWidth && box.scrollWidth > box.clientWidth &&
        heading.left === table.left && heading.right === table.right ? 'table scroll' : 'overflow'
    })()
    """, "table scroll",
    """
    const picker = d.querySelector('#width')
    picker.value = 'full'
    picker.dispatchEvent(new panel.contentWindow.Event('change'))
    d.querySelector('#plus').click()
    """
  ),
  (
    "d.querySelector('h1').getBoundingClientRect().left + ':' + d.querySelector('#reset').textContent",
    "32:110%", "panel.width = '800'"
  ),
  (
    """
    (() => {
      const main = d.querySelector('main'), heading = d.querySelector('h1').getBoundingClientRect()
      const gap = main.clientWidth * 0.048
      return Math.abs(heading.left - gap) < 0.5 && Math.abs(main.clientWidth - heading.right - gap) < 0.5
        ? '4.8% margins' : 'unexpected margins'
    })()
    """, "4.8% margins", "panel.width = '400'; update()"
  ),
  (
    "d.querySelector('#notice').hidden+':'+d.querySelector('h1').innerText", "false:첫 문서",
    "d.querySelector('#later').click()"
  ),
  (
    "d.querySelector('#notice').hidden+':'+d.querySelector('h1').innerText", "true:첫 문서",
    "d.querySelector('#reload').click()"
  ),
  ("d.querySelector('h1')?.innerText", "새 문서", "text='# 다시 열기'; panel.srcdoc = panel.srcdoc"),
  (
    "d.querySelector('h1')?.innerText + ':' + d.querySelector('#width')?.value + ':' + d.querySelector('#reset')?.textContent",
    "다시 열기:full:110%", ""
  ),
]
func step(_ i: Int) {
  if i == steps.count { exit(0) }
  let (js, expected, next) = steps[i]
  let deadline = Date().addingTimeInterval(4)
  func poll() {
    web.evaluateJavaScript("(()=>{const d=panel.contentDocument;return " + js + "})()") { v, e in
      if v as? String == expected {
        print("pass", expected)
        web.evaluateJavaScript("(()=>{const d=panel.contentDocument;" + next + "})()") { _, _ in
          step(i + 1)
        }
      } else if Date() > deadline {
        print("fail", expected, v ?? "", e as Any)
        web.evaluateJavaScript("panel.contentDocument.body.innerText.slice(0,350)") { v, _ in
          print(v as Any)
          exit(1)
        }
      } else {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { poll() }
      }
    }
  }
  poll()
}
step(0)
app.run()
