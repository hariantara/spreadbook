import SwiftUI
import AppKit

struct AlbumSettingsView: View {
    @Environment(AlbumStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = AlbumSettings()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Album Settings")
                .font(.title2.bold())
                .padding([.horizontal, .top], 20)

            Form {
                Section("Page size") {
                    Picker("Preset", selection: presetBinding) {
                        ForEach(PageSizePreset.all) { Text($0.name).tag($0.name) }
                        Text("Custom").tag("Custom")
                    }
                    TextField("Page width (inches)", value: $draft.pageWidth, format: .number)
                    TextField("Page height (inches)", value: $draft.pageHeight, format: .number)
                    LabeledContent("Spread (two pages)",
                                   value: "\(fmt(draft.pageWidth * 2)) × \(fmt(draft.pageHeight)) in")
                }
                Section("Layout") {
                    TextField("Outer margin (inches)", value: $draft.margin, format: .number)
                    TextField("Space between photos (inches)", value: $draft.gap, format: .number)
                    Stepper("Photos per spread (Auto Design): \(draft.photosPerSpread)",
                            value: $draft.photosPerSpread, in: 1...Spread.maxPhotos)
                    Toggle("Keep photos off the center fold", isOn: $draft.avoidGutter)
                    ColorPicker("Background color", selection: colorBinding, supportsOpacity: false)
                }
                Section("Print export") {
                    TextField("Resolution (DPI)", value: $draft.dpi, format: .number)
                    TextField("Bleed (inches)", value: $draft.bleed, format: .number)
                    let (w, h) = Exporter.pixelSize(draft.sanitized())
                    LabeledContent("Exported file size", value: "\(w) × \(h) px, sRGB JPEG")
                }
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Apply") {
                    store.applySettings(draft)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(20)
        }
        .frame(width: 500, height: 640)
        .onAppear { draft = store.project.settings }
    }

    private var presetBinding: Binding<String> {
        Binding(
            get: {
                PageSizePreset.all.first {
                    abs($0.width - draft.pageWidth) < 0.01 && abs($0.height - draft.pageHeight) < 0.01
                }?.name ?? "Custom"
            },
            set: { name in
                if let p = PageSizePreset.all.first(where: { $0.name == name }) {
                    draft.pageWidth = p.width
                    draft.pageHeight = p.height
                }
            })
    }

    private var colorBinding: Binding<Color> {
        Binding(
            get: { Color(cgColor: draft.background.cgColor) },
            set: { color in
                if let c = NSColor(color).usingColorSpace(.sRGB) {
                    draft.background = RGBColor(r: c.redComponent, g: c.greenComponent, b: c.blueComponent)
                }
            })
    }
}
