import Combine
import Foundation

private struct MacRelease: Decodable {
  struct Asset: Decodable {
    let name: String
    let state: String
  }

  let tag_name: String
  let draft: Bool
  let assets: [Asset]

  // ViewMei publishes pre-releases with ordinary vX.Y.Z tags. A plugin ZIP alone
  // does not mean the Mac application is available for download.
  var version: String? {
    guard !draft, tag_name.first == "v" else { return nil }
    let value = String(tag_name.dropFirst())
    let parts = value.split(separator: ".", omittingEmptySubsequences: false)
    guard parts.count == 3,
      parts.allSatisfy({ part in UInt(part).map { String($0) == part } ?? false }),
      assets.contains(where: {
        $0.state == "uploaded" && $0.name == "ViewMei-\(value)-arm64.dmg"
      })
    else { return nil }
    return value
  }
}

enum ViewMeiReleases {
  static func latest(in data: Data) throws -> String {
    let releases = try JSONDecoder().decode([MacRelease].self, from: data)
    guard let version = releases.compactMap(\.version).max(by: {
      $0.compare($1, options: .numeric) == .orderedAscending
    }) else { throw URLError(.cannotParseResponse) }
    return version
  }

  static func fetch() async throws -> String {
    let url = URL(string: "https://api.github.com/repos/PurpleRinn/ViewMei/releases?per_page=30")!
    var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
    request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
    request.setValue("ViewMei-macOS", forHTTPHeaderField: "User-Agent")
    request.httpShouldHandleCookies = false
    let (data, response) = try await URLSession.shared.data(for: request)
    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw URLError(.badServerResponse)
    }
    return try latest(in: data)
  }
}

@MainActor
final class AppUpdates: ObservableObject {
  static let skippedVersionKey = "updates.skippedVersion"

  enum Status: Equatable {
    case idle, checking, latest(String), failed
  }

  let current: String
  @Published private(set) var status: Status = .idle
  private let fetch: @MainActor () async throws -> String
  private let offer: @MainActor (String) -> Void

  init(
    current: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—",
    offer: @escaping @MainActor (String) -> Void = { _ in },
    fetch: @escaping @MainActor () async throws -> String = ViewMeiReleases.fetch
  ) {
    self.current = current
    self.fetch = fetch
    self.offer = offer
  }

  var updateURL: URL? {
    guard case let .latest(version) = status,
      current.compare(version, options: .numeric) == .orderedAscending else { return nil }
    return URL(string: "https://github.com/PurpleRinn/ViewMei/releases/tag/v\(version)")
  }

  func showsBadge(skipping skipped: String) -> Bool {
    guard case let .latest(version) = status else { return false }
    return version != skipped && updateURL != nil
  }

  func offerInstallation() {
    guard case let .latest(version) = status, updateURL != nil else { return }
    offer(version)
  }

  func check(interactive: Bool = false) async {
    guard status != .checking else { return }
    status = .checking
    do {
      status = .latest(try await fetch())
      if interactive { offerInstallation() }
    } catch {
      status = .failed
    }
  }
}
