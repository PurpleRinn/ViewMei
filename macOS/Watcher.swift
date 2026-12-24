import Foundation

/// Watch the open vnode. Editors often replace it with a newly renamed temporary file.
final class Watcher {
  private let url: URL
  private let change: () -> Void
  private var source: DispatchSourceFileSystemObject?
  private var pending: DispatchWorkItem?
  private var retry: DispatchWorkItem?

  init(_ url: URL, change: @escaping () -> Void) {
    self.url = url
    self.change = change
    attach()
  }
  func attach(attempt: Int = 0) {
    retry?.cancel()
    source?.cancel()
    source = nil
    let fd = open(url.path, O_EVTONLY | O_CLOEXEC)
    if fd < 0 {
      if attempt < 6 {
        let work = DispatchWorkItem { [weak self] in self?.attach(attempt: attempt + 1) }
        retry = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08 * Double(1 << attempt), execute: work)
      }
      return
    }
    let watch = DispatchSource.makeFileSystemObjectSource(
      fileDescriptor: fd,
      eventMask: [.write, .extend, .delete, .rename, .revoke, .attrib], queue: .main)
    watch.setCancelHandler { close(fd) }
    watch.setEventHandler { [weak self] in
      guard let self, let event = self.source?.data else { return }
      self.schedule()
      if !event.isDisjoint(with: [.delete, .rename, .revoke]) { self.attach() }
    }
    source = watch
    watch.resume()
    if attempt > 0 { schedule() }
  }
  private func schedule() {
    pending?.cancel()
    let work = DispatchWorkItem { [weak self] in self?.change() }
    pending = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: work)
  }
  deinit {
    pending?.cancel()
    retry?.cancel()
    source?.cancel()
  }
}
