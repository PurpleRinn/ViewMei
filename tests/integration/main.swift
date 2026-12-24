import AppKit
import WebKit

let app = NSApplication.shared
let bundle = Bundle(path: CommandLine.arguments[1])!
let testFile = FileManager.default.temporaryDirectory.appendingPathComponent(
  UUID().uuidString + ".md")
let sample = try String(contentsOfFile: "fixtures/reading.md", encoding: .utf8)
try sample.write(to: testFile, atomically: true, encoding: .utf8)
let viewer = Viewer(file: testFile, bundle: bundle)
let started = Date()
func finish(_ n: Int32) {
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
viewer.window.orderFront(nil)
check("document.querySelector('h1')?.textContent", "ViewMei 읽기 테스트") {
  print("first DOM", Date().timeIntervalSince(started))
  viewer.command("index")
  viewer.command("plus")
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
          finish(0)
        }
      }
    }
  }
}
app.run()
