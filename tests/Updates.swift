import Foundation

@main
struct UpdateTests {
  @MainActor
  static func main() async throws {
    let releases = Data("""
      [
        {"tag_name":"v2.0.0","draft":true,"assets":[{"state":"uploaded","name":"ViewMei-2.0.0-arm64.dmg"}]},
        {"tag_name":"v1.0.0","draft":false,"assets":[{"state":"uploaded","name":"ViewMei-Codex-1.0.0.zip"}]},
        {"tag_name":"v0.4.0","draft":false,"assets":[{"state":"starter","name":"ViewMei-0.4.0-arm64.dmg"}]},
        {"tag_name":"v0.1.9","draft":false,"assets":[{"state":"uploaded","name":"ViewMei-0.1.9-arm64.dmg"}]},
        {"tag_name":"v0.1.10","prerelease":true,"draft":false,"assets":[{"state":"uploaded","name":"ViewMei-0.1.10-arm64.dmg"}]},
        {"tag_name":"v0.1.11-rc","draft":false,"assets":[{"state":"uploaded","name":"ViewMei-0.1.11-rc-arm64.dmg"}]}
      ]
      """.utf8)
    let latest = try ViewMeiReleases.latest(in: releases)
    precondition(latest == "0.1.10")
    for response in ["[]", "{}", "invalid"] {
      precondition((try? ViewMeiReleases.latest(in: Data(response.utf8))) == nil)
    }
    print("pass numeric tags, pre-releases, Mac assets and invalid responses")

    for current in ["0.1.9", "0.1.10", "0.2.0"] {
      var offers: [String] = []
      let updates = AppUpdates(current: current, offer: { offers.append($0) }) { latest }
      await updates.check()
      precondition(offers.isEmpty)
      precondition(!updates.showsBadge(skipping: latest))
      precondition(updates.showsBadge(skipping: "0.1.9") == (current == "0.1.9"))
      await updates.check(interactive: true)
      precondition(updates.status == .latest(latest))
      if current == "0.1.9" {
        precondition(offers == [latest])
        updates.offerInstallation()
        precondition(offers == [latest, latest])
        precondition(updates.updateURL?.absoluteString == "https://github.com/PurpleRinn/ViewMei/releases/tag/v0.1.10")
      } else {
        updates.offerInstallation()
        precondition(offers.isEmpty)
        precondition(updates.updateURL == nil)
      }
    }
    print("pass upgrade, same version and newer local build")

    var calls = 0
    var pending: CheckedContinuation<String, Error>?
    let updates = AppUpdates(current: "0.1.9", fetch: {
      calls += 1
      if calls == 1 {
        return try await withCheckedThrowingContinuation { pending = $0 }
      }
      return latest
    })
    let first = Task { await updates.check() }
    while pending == nil { await Task.yield() }
    await updates.check()
    pending?.resume(throwing: URLError(.notConnectedToInternet))
    await first.value
    precondition(calls == 1 && updates.status == .failed && updates.updateURL == nil)
    await updates.check()
    precondition(calls == 2 && updates.status == .latest(latest))
    print("pass overlapping requests, offline status and manual retry")
  }
}
