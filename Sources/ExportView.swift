import SwiftUI
import AppKit

/// The Export window: where to save, which format, which spreads, and whether to split into pages.
struct ExportView: View {
    @Environment(AlbumStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var options = ExportOptions.fromDefaults()

    var body: some View {
        let count = store.project.spreads.count
        let selected = options.allSpreads ? Array(0..<count) : (SpreadRange.parse(options.range, count: count) ?? [])
        let rangeInvalid = !options.allSpreads && !options.range.isEmpty && SpreadRange.parse(options.range, count: count) == nil
        let pages = store.exportJobs(options).count
        let s = store.project.settings
        let (pxW, pxH) = options.singlePages ? Exporter.singlePagePixelSize(s) : Exporter.pixelSize(s)

        VStack(spacing: 0) {
            VStack(spacing: 6) {
                Text("Exporting \(selected.count) spread\(selected.count == 1 ? "" : "s")")
                    .font(.system(size: 26, weight: .light))
                Text(options.singlePages
                     ? "\(pages) page file\(pages == 1 ? "" : "s"), about \(pxW) × \(pxH) px at \(Int(s.dpi)) DPI"
                     : "\(pxW) × \(pxH) px at \(Int(s.dpi)) DPI, trim included, \(s.colorProfile.title)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .background(Color(nsColor: .textBackgroundColor))

            Divider()

            Form {
                Section {
                    HStack {
                        Text(options.folder?.path ?? "No folder chosen")
                            .lineLimit(1)
                            .truncationMode(.head)
                            .foregroundStyle(options.folder == nil ? .secondary : .primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .help(options.folder?.path ?? "")
                        Button("Choose…") { chooseFolder() }
                    }
                } header: { Text("Save to") }

                Section {
                    Picker("Format", selection: $options.format) {
                        ForEach(ExportFormat.allCases) { Text($0.title).tag($0) }
                    }
                    if options.format == .jpeg || options.format == .pdf {
                        HStack {
                            Slider(value: $options.jpegQuality, in: 0.6...1, step: 0.01) {
                                Text("JPG quality")
                            }
                            Text("\(Int((options.jpegQuality * 100).rounded()))%")
                                .monospacedDigit()
                                .frame(width: 40, alignment: .trailing)
                        }
                    }
                    Text(formatNote).font(.caption).foregroundStyle(.secondary)
                } header: { Text("Output format") }

                Section {
                    Picker("Spreads", selection: $options.allSpreads) {
                        Text("All spreads").tag(true)
                        Text("Spread range").tag(false)
                    }
                    .pickerStyle(.radioGroup)
                    if !options.allSpreads {
                        TextField("Spread range", text: $options.range, prompt: Text("1, 2, 5-7"))
                        if rangeInvalid {
                            Text("Use spread numbers from 1 to \(count), for example 1, 2, 5-7")
                                .font(.caption).foregroundStyle(.red)
                        }
                    }
                    Toggle("Export as single pages", isOn: $options.singlePages)
                        .help("Split each spread into its left and right page, named by page number")
                } header: { Text("Output range") }
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Export for Print") {
                    store.export(options)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(options.folder == nil || selected.isEmpty)
            }
            .padding(16)
        }
        .frame(width: 560, height: 640)
    }

    private var formatNote: String {
        switch options.format {
        case .jpeg: "One JPG file per spread. Accepted by most album labs."
        case .tiff: "One TIFF file per spread, lossless (LZW). Large files."
        case .png: "One PNG file per spread, lossless. Large files."
        case .pdf: "All spreads in one PDF, one page each at print size."
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.message = "Choose a folder for the exported album"
        panel.prompt = "Choose"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = options.folder
        if panel.runModal() == .OK, let url = panel.url { options.folder = url }
    }
}
