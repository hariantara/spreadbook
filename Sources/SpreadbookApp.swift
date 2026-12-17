import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated { AlbumStore.current?.writeAutosaveNow() }
    }
}

@main
struct SpreadbookApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store = AlbumStore()
    @StateObject private var updater = Updater()

    var body: some Scene {
        Window("Spreadbook", id: "main") {
            ContentView()
                .environment(store)
                .frame(minWidth: 1100, minHeight: 680)
        }
        .defaultSize(width: 1440, height: 900)
        .commands {
            AppCommands(store: store)
            CommandGroup(after: .appInfo) { CheckForUpdatesButton(updater: updater) }
        }
    }
}

struct AppCommands: Commands {
    let store: AlbumStore

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Album…") { store.showNewAlbum = true }
                .keyboardShortcut("n")
            Button("Open Album…") { store.openWithPanel() }
                .keyboardShortcut("o")
            Divider()
            Button("Import Photos…") { store.importWithPanel() }
                .keyboardShortcut("i", modifiers: [.command, .shift])
        }
        CommandGroup(replacing: .saveItem) {
            Button("Save") { store.save() }
                .keyboardShortcut("s")
            Button("Save As…") { store.saveAs() }
                .keyboardShortcut("s", modifiers: [.command, .shift])
            Divider()
            Button("Export Album…") { store.exportWithPanel() }
                .keyboardShortcut("e", modifiers: [.command, .shift])
        }
        CommandGroup(replacing: .undoRedo) {
            Button("Undo") { store.undo() }
                .keyboardShortcut("z")
                .disabled(!store.canUndo)
            Button("Redo") { store.redo() }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!store.canRedo)
        }
        CommandGroup(before: .toolbar) {
            Button("Select Tool") { store.tool = .select }
            Button("Hand Tool") { store.tool = .hand }
            Divider()
            Button("Zoom In") { store.zoomIn() }
                .keyboardShortcut("=")
            Button("Zoom Out") { store.zoomOut() }
                .keyboardShortcut("-")
            Button("Zoom to Fit") { store.zoomToFit() }
                .keyboardShortcut("0")
            Divider()
        }
        CommandMenu("Album") {
            Button("Auto Design Unused Photos") { store.autoDesign() }
                .keyboardShortcut("d", modifiers: [.command, .shift])
            Button("Next Layout") { store.shuffleCurrent(1) }
                .keyboardShortcut("l")
            Button("Previous Layout") { store.shuffleCurrent(-1) }
                .keyboardShortcut("l", modifiers: [.command, .shift])
            Divider()
            Button("New Spread") { store.addEmptySpread() }
                .keyboardShortcut("n", modifiers: [.command, .shift])
            Button("Previous Spread") { store.selectAdjacentSpread(-1) }
                .keyboardShortcut(.leftArrow, modifiers: .command)
            Button("Next Spread") { store.selectAdjacentSpread(1) }
                .keyboardShortcut(.rightArrow, modifiers: .command)
            Divider()
            Button("Deselect") { store.deselect() }
                .keyboardShortcut(.escape, modifiers: [])
                .disabled(!store.canDeselect)
            Divider()
            Button("Album Settings…") { store.showSettings = true }
                .keyboardShortcut(",", modifiers: [.command, .shift])
        }
    }
}
