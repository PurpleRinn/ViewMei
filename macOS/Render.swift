import Foundation
import JavaScriptCore

enum DocumentError: LocalizedError {
  case tooLarge, invalidText, failed
  var errorDescription: String? {
    switch self {
    case .tooLarge: return "20MB 이하의 마크다운 파일을 열어 주세요."
    case .invalidText: return "UTF-8 형식의 텍스트를 읽을 수 없습니다."
    case .failed: return "문서를 표시할 수 없습니다."
    }
  }
}

// Each renderer belongs to a single serial queue. The page never receives a file path.
final class Renderer {
  let bundle: Bundle
  private var js: JSContext?
  init(bundle: Bundle = .main) { self.bundle = bundle }

  func render(_ url: URL) throws -> String {
    guard let script = bundle.url(forResource: "core", withExtension: "js") else {
      throw DocumentError.failed
    }
    let attrs = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
    guard attrs.isRegularFile == true, (attrs.fileSize ?? 0) <= 20 * 1024 * 1024 else {
      throw DocumentError.tooLarge
    }
    let raw = try Data(contentsOf: url)
    guard let text = String(data: raw, encoding: .utf8) else { throw DocumentError.invalidText }
    if js == nil {
      let ctx = JSContext()
      ctx?.evaluateScript(try String(contentsOf: script, encoding: .utf8))
      js = ctx
    }
    guard
      let result = js?.objectForKeyedSubscript("ViewMei")?.invokeMethod(
        "render", withArguments: [text, true]),
      let value = result.forProperty("html"), value.isString, var html = value.toString()
    else { throw DocumentError.failed }
    let refs = result.forProperty("refs")?.toArray() as? [String] ?? []
    if refs.isEmpty { return html }
    let base = url.deletingLastPathComponent().resolvingSymlinksInPath().standardizedFileURL
    var budget = 12 * 1024 * 1024
    let types = ["png": "png", "jpg": "jpeg", "jpeg": "jpeg", "gif": "gif", "webp": "webp"]
    for (index, ref) in refs.enumerated().reversed() {
      let token = "src=\"viewmei-image:\(index)\""
      guard budget > 0, let path = ref.removingPercentEncoding, !path.hasPrefix("/"),
        !path.split(separator: "/").contains("..")
      else { continue }
      let file = base.appendingPathComponent(path).resolvingSymlinksInPath().standardizedFileURL
      guard file.path.hasPrefix(base.path + "/"), let mime = types[file.pathExtension.lowercased()],
        let info = try? file.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
        info.isRegularFile == true,
        (info.fileSize ?? Int.max) <= budget, let data = try? Data(contentsOf: file),
        data.count <= budget
      else { continue }
      budget -= data.count
      html = html.replacingOccurrences(
        of: token, with: "src=\"data:image/\(mime);base64,\(data.base64EncodedString())\"")
    }
    return html
  }
}
