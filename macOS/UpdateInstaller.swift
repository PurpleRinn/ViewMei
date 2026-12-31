import AppKit
import Sparkle

/// GitHub discovers the version. Sparkle verifies its signed feed, asks for
/// consent and manages the download, replacement and relaunch.
@MainActor
final class UpdateInstaller: NSObject, SPUUpdaterDelegate {
  private var controller: SPUStandardUpdaterController?
  private var version = ""
  private var release: String {
    "https://github.com/PurpleRinn/ViewMei/releases/download/v\(version)"
  }

  func present(version: String) {
    if let controller, controller.updater.sessionInProgress {
      controller.checkForUpdates(nil)
      return
    }
    self.version = version
    if controller == nil {
      let updater = SPUStandardUpdaterController(
        startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
      do {
        try updater.updater.start()
        controller = updater
      } catch {
        let alert = NSAlert(error: error)
        alert.messageText = "업데이트 설치를 시작할 수 없습니다."
        alert.runModal()
        return
      }
    }
    controller?.checkForUpdates(nil)
  }

  func feedURLString(for updater: SPUUpdater) -> String? {
    "\(release)/appcast.xml"
  }

  func updater(_ updater: SPUUpdater, userDidMake choice: SPUUserUpdateChoice,
               forUpdate item: SUAppcastItem, state: SPUUserUpdateState) {
    // Sparkle handles manual retries. Mirror only explicit skips for our startup badge.
    if choice == .skip {
      UserDefaults.standard.set(item.displayVersionString, forKey: AppUpdates.skippedVersionKey)
    }
  }

  func updater(_ updater: SPUUpdater, shouldProceedWithUpdate item: SUAppcastItem,
               updateCheck: SPUUpdateCheck) throws {
    guard item.displayVersionString == version,
          item.fileURL?.absoluteString == "\(release)/ViewMei-\(version)-arm64.dmg" else {
      throw NSError(domain: "dev.viewmei.reader.updates", code: 1, userInfo: [
        NSLocalizedDescriptionKey: "업데이트 정보가 선택한 버전과 일치하지 않습니다."
      ])
    }
  }
}
