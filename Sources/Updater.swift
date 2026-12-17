import SwiftUI
import Sparkle

/// Checks GitHub for new versions with Sparkle and installs them.
/// Sparkle asks the user on the second launch whether to check automatically.
@MainActor
final class Updater: NSObject, ObservableObject, SPUUpdaterDelegate {
    @Published private(set) var canCheckForUpdates = false
    private var controller: SPUStandardUpdaterController?

    /// SPREADBOOK_FEED_URL points the updater at another appcast, for testing an update end to end.
    private let feedOverride = ProcessInfo.processInfo.environment["SPREADBOOK_FEED_URL"]

    override init() {
        super.init()
        #if DEBUG
        // Debug builds don't offer the released app as an update unless a test feed is given.
        let start = feedOverride != nil
        #else
        let start = true
        #endif
        let controller = SPUStandardUpdaterController(startingUpdater: start, updaterDelegate: self,
                                                      userDriverDelegate: nil)
        self.controller = controller
        controller.updater.publisher(for: \.canCheckForUpdates).assign(to: &$canCheckForUpdates)
    }

    func checkForUpdates() { controller?.checkForUpdates(nil) }

    nonisolated func feedURLString(for updater: SPUUpdater) -> String? {
        ProcessInfo.processInfo.environment["SPREADBOOK_FEED_URL"]
    }
}

struct CheckForUpdatesButton: View {
    @ObservedObject var updater: Updater

    var body: some View {
        Button("Check for Updates…") { updater.checkForUpdates() }
            .disabled(!updater.canCheckForUpdates)
    }
}
