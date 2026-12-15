import SwiftUI

struct ContentView: View {
    @Environment(AlbumStore.self) private var store

    var body: some View {
        @Bindable var store = store
        HSplitView {
            PhotoLibraryView()
                .frame(minWidth: 220, idealWidth: 280, maxWidth: 440)
            VStack(spacing: 0) {
                if let spread = store.selectedSpread, let index = store.selectedSpreadIndex {
                    LayoutStrip(spread: spread, index: index)
                    Divider()
                }
                SpreadEditorView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Divider()
                SpreadStripView()
                    .frame(height: 136)
            }
            .frame(minWidth: 520)
            InspectorView()
                .frame(minWidth: 250, idealWidth: 280, maxWidth: 360)
        }
        .navigationTitle(store.windowTitle)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Picker("Tool", selection: $store.tool) {
                    Image(systemName: "cursorarrow").help("Select tool: click and edit photos (V)")
                        .tag(EditorTool.select)
                    Image(systemName: "hand.raised").help("Hand tool: drag to move around or swipe to the next spread (H)")
                        .tag(EditorTool.hand)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            ToolbarItemGroup {
                Button { store.importWithPanel() } label: {
                    Label("Import", systemImage: "photo.badge.plus")
                }
                .help("Import photos or folders")
                Button { store.autoDesign() } label: {
                    Label("Auto Design", systemImage: "wand.and.stars")
                }
                .help("Lay out all unused photos into new spreads")
                Button { store.showSettings = true } label: {
                    Label("Album Settings", systemImage: "slider.horizontal.3")
                }
                .help("Album size, margins, print resolution")
                Button { store.exportWithPanel() } label: {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
                .help("Export the album for print: JPG, TIFF, PNG or PDF")
            }
        }
        .sheet(isPresented: $store.showSettings) {
            AlbumSettingsView()
        }
        .sheet(isPresented: $store.showNewAlbum) {
            NewAlbumView()
        }
        .sheet(isPresented: $store.showExport) {
            ExportView()
        }
        .alert("Spreadbook", isPresented: Binding(
            get: { store.alertMessage != nil },
            set: { if !$0 { store.alertMessage = nil } }
        )) {
            Button("OK") { store.alertMessage = nil }
        } message: {
            Text(store.alertMessage ?? "")
        }
        .overlay(alignment: .bottom) { StatusOverlay().padding(.bottom, 150) }
    }
}

private struct StatusOverlay: View {
    @Environment(AlbumStore.self) private var store

    var body: some View {
        Group {
            if let progress = store.exportProgress {
                HStack(spacing: 10) {
                    ProgressView(value: progress).frame(width: 160)
                    Text("Exporting \(Int(progress * 100))%")
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.regularMaterial, in: Capsule())
            } else if store.isImporting {
                HStack(spacing: 10) {
                    ProgressView().controlSize(.small)
                    Text("Reading photos…")
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.regularMaterial, in: Capsule())
            } else if let message = store.statusMessage {
                Text(message)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(.regularMaterial, in: Capsule())
            }
        }
        .animation(.easeInOut(duration: 0.2), value: store.statusMessage)
        .allowsHitTesting(false)
    }
}
