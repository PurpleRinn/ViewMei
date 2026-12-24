import Quartz
import UniformTypeIdentifiers

final class PreviewProvider: QLPreviewProvider, QLPreviewingController {
  func providePreview(for request: QLFilePreviewRequest) async throws -> QLPreviewReply {
    let url = request.fileURL
    try Task.checkCancellation()
    let content = try Renderer().render(url)
    try Task.checkCancellation()
    let cssURL = Bundle.main.url(forResource: "document", withExtension: "css")!
    let css = try String(contentsOf: cssURL, encoding: .utf8)
    let html = """
      <!doctype html><html lang="ko"><head><meta charset="utf-8">
      <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src data:; base-uri 'none'">
      <style>\(css)</style></head><body><article>\(content)</article></body></html>
      """
    let data = Data(html.utf8)
    return QLPreviewReply(dataOfContentType: .html, contentSize: CGSize(width: 920, height: 960)) {
      reply in
      reply.stringEncoding = .utf8
      return data
    }
  }
}
