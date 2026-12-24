import Foundation
import JavaScriptCore

let context = JSContext()!
context.exceptionHandler = { _, e in
  print(e as Any)
  exit(1)
}
context.evaluateScript(try String(contentsOfFile: "build/core.js", encoding: .utf8))
let md = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
let doc = context.objectForKeyedSubscript("ViewMei")!.invokeMethod("render", withArguments: [md])!
let html = doc.forProperty("html")!.toString()!
print(html.prefix(800))
print("Titles:", doc.forProperty("headings")!.forProperty("length")!.toInt32())
