import AppKit
import WebKit

let app = NSApplication.shared
let bundle = Bundle(path: CommandLine.arguments[1])!
let testFile = FileManager.default.temporaryDirectory.appendingPathComponent(
  UUID().uuidString + ".md")
let sample = try String(contentsOfFile: "fixtures/reading.md", encoding: .utf8)
try sample.write(to: testFile, atomically: true, encoding: .utf8)
let suite = "dev.viewmei.test." + UUID().uuidString
let defaults = UserDefaults(suiteName: suite)!
var viewer = Viewer(file: testFile, bundle: bundle, defaults: defaults)
let started = Date()
func finish(_ n: Int32) {
  defaults.removePersistentDomain(forName: suite)
  try? FileManager.default.removeItem(at: testFile)
  exit(n)
}
func check(_ code: String, _ target: String, _ done: @escaping () -> Void) {
  let deadline = Date().addingTimeInterval(4)
  func poll() {
    viewer.web.evaluateJavaScript(code) { value, error in
      if String(describing: value ?? "") == target {
        print("pass", target)
        done()
      } else if Date() > deadline {
        print("failed", target, value ?? "", error as Any, viewer.web.frame, viewer.web.url as Any)
        finish(1)
      } else {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { poll() }
      }
    }
  }
  poll()
}
let layout = """
  (() => {
    const frame = selector => document.querySelector(selector).getBoundingClientRect()
    const heading = frame('article h2')
    const main = document.querySelector('main')
    if (main.scrollWidth > main.clientWidth) return 'page overflow'
    const type = document.querySelector('tbody tr:nth-child(2) td:last-child')
    const range = document.createRange()
    range.selectNodeContents(type)
    if (range.getClientRects().length > 1) return 'wrapped type'
    for (const selector of ['.callout', '.table', 'pre']) {
      const rect = frame(selector)
      if (Math.abs(rect.left - heading.left) > 0.5 || Math.abs(rect.right - heading.right) > 0.5)
        return selector + ' width ' + rect.width + ' vs ' + heading.width
    }
    return 'aligned'
  })()
  """
let widths = """
  (() => {
    const picker = document.querySelector('#width')
    let previous = 0
    for (const key of ['narrow', 'standard', 'wide', 'full']) {
      picker.value = key
      picker.dispatchEvent(new Event('change'))
      const width = document.querySelector('h2').getBoundingClientRect().width
      if (key === 'standard' && width !== 760) return 'standard width ' + width
      if (key !== 'standard' && width <= previous) return 'width ' + key + ' ' + width
      if (key === 'full') {
        const gap = (document.querySelector('main').clientWidth - width) / 2
        if (Math.abs(gap - 48) > 0.5) return 'full margin ' + gap
      }
      if (document.querySelector('#reset').textContent !== '100%') return 'zoom changed'
      const alignment = \(layout)
      if (alignment !== 'aligned') return alignment
      previous = width
    }
    return 'four widths'
  })()
  """
viewer.window.setContentSize(NSSize(width: 1200, height: 720))
viewer.window.orderFront(nil)
check("document.querySelector('h1')?.textContent", "ViewMei 읽기 테스트") {
  print("first DOM", Date().timeIntervalSince(started))
  check(widths, "four widths") {
    viewer.command("index")
    viewer.command("plus")
    check(layout, "aligned") {
      checkReaderTools()
    }
  }
}
func checkReaderTools() {
  check(
    "document.querySelectorAll('nav button').length+':'+document.querySelector('#reset').textContent",
    "5:110%"
  ) {
    viewer.command("focusFind")
    viewer.web.evaluateJavaScript(
      "const q=document.querySelector('input[type=search]');q.value='회원';q.dispatchEvent(new Event('input'))"
    )
    check("document.querySelector('output').textContent", "1 / 4") {
      viewer.command("close")
      try! (sample + "\n\n## 변경 확인\n").write(to: testFile, atomically: true, encoding: .utf8)
      check("document.querySelector('article').lastElementChild.innerText", "변경 확인") {
        try! (sample + "\n\n## 두 번째 변경\n").write(to: testFile, atomically: false, encoding: .utf8)
        check("document.querySelector('article').lastElementChild.innerText", "두 번째 변경") {
          reopen()
        }
      }
    }
  }
}
func reopen() {
  viewer.window.close()
  let other = URL(fileURLWithPath: "fixtures/reading.md")
  viewer = Viewer(file: other, bundle: bundle, defaults: UserDefaults(suiteName: suite)!)
  viewer.window.orderFront(nil)
  check("""
    (() => {
      const get = s => document.querySelector(s)
      if (!get('h1')) return ''
      return [get('#width').value, get('.width-picker span').textContent, get('article').dataset.width,
        get('#reset').textContent, get('nav').hidden, get('#finder').hidden].join(':')
    })()
    """, "full:창에 맞춤:full:110%:true:true") {
      viewer.command("reset")
      check("document.querySelector('#reset').textContent", "100%") {
        guard defaults.integer(forKey: "reader.zoom") == 100,
          defaults.string(forKey: "reader.width") == "full" else { finish(1); return }
        finish(0)
      }
    }
}
app.run()
