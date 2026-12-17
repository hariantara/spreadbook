import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// Album Settings sheet: edits the current album's specifications.
struct AlbumSettingsView: View {
    @Environment(AlbumStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = AlbumSettings()

    var body: some View {
        VStack(spacing: 0) {
            Text("Album Settings")
                .font(.title2.bold())
                .padding(.vertical, 16)
            Divider()
            SpecForm(settings: $draft)
            Divider()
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
            .padding(16)
        }
        .frame(width: 580, height: 740)
        .onAppear { draft = store.project.settings }
    }
}

/// New Album sheet: pick a standard album size or enter custom specifications.
struct NewAlbumView: View {
    @Environment(AlbumStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private enum Tab { case standard, custom }
    @State private var tab = Tab.standard
    @State private var format = AlbumFormat.square
    @State private var sizeIndex = 2
    @State private var draft = AlbumSettings()

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Text("New Album").font(.title2.bold())
                Picker("", selection: $tab) {
                    Text("Standard Size").tag(Tab.standard)
                    Text("Custom").tag(Tab.custom)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 300)
            }
            .padding(.vertical, 16)
            Divider()

            if tab == .standard {
                standardTab
            } else {
                SpecForm(settings: $draft)
            }

            Divider()
            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                if !store.project.photos.isEmpty {
                    Text("Your current album stays available with Undo (⌘Z).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button("Create Album") {
                    store.newAlbum(settings: draft)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
            .padding(16)
        }
        .frame(width: 580, height: 740)
        .onAppear {
            draft = store.project.settings
            draft.units = .centimeters
            applyStandardSize()
        }
    }

    private var standardTab: some View {
        let sizes = format.sizesCM
        return VStack(alignment: .leading, spacing: 20) {
            Text("Album format").font(.headline)
            HStack(alignment: .bottom, spacing: 24) {
                ForEach(AlbumFormat.allCases) { f in
                    VStack(spacing: 6) {
                        AlbumFormatIcon(format: f, selected: f == format)
                        Text(f.title).font(.callout)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        format = f
                        sizeIndex = min(sizeIndex, f.sizesCM.count - 1)
                        applyStandardSize()
                    }
                }
            }

            Picker("Page size (cm)", selection: $sizeIndex) {
                ForEach(sizes.indices, id: \.self) { i in
                    Text("\(fmt(sizes[i].0)) × \(fmt(sizes[i].1)) cm").tag(i)
                }
            }
            .frame(width: 300)
            .onChange(of: sizeIndex) { _, _ in applyStandardSize() }

            VStack(alignment: .leading, spacing: 4) {
                let s = draft.sanitized()
                let (w, h) = Exporter.pixelSize(s)
                Text("Open spread: \(LengthUnit.centimeters.format(s.pageWidth * 2, dpi: s.dpi)) × \(LengthUnit.centimeters.format(s.pageHeight, dpi: s.dpi))")
                Text("Exported spread: \(w) × \(h) px at \(Int(s.dpi)) DPI, trim included")
            }
            .font(.callout)
            .foregroundStyle(.secondary)

            Label("Every lab has its own trim and safe-zone requirements. Check yours in the Custom tab, then save it as a preset to reuse.",
                  systemImage: "info.circle")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func applyStandardSize() {
        let sizes = format.sizesCM
        guard sizes.indices.contains(sizeIndex) else { return }
        draft.pageWidth = sizes[sizeIndex].0 / 2.54
        draft.pageHeight = sizes[sizeIndex].1 / 2.54
    }
}

private struct AlbumFormatIcon: View {
    let format: AlbumFormat
    let selected: Bool

    var body: some View {
        let size: CGSize = switch format {
        case .square: CGSize(width: 96, height: 96)
        case .landscape: CGSize(width: 136, height: 96)
        case .portrait: CGSize(width: 78, height: 96)
        }
        let color = selected ? Color.accentColor : Color.secondary
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 6)
                .fill(selected ? Color.accentColor.opacity(0.08) : Color.clear)
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(color, lineWidth: selected ? 2 : 1.2)
            Rectangle().fill(color).frame(width: 1.2).padding(.vertical, 1).offset(x: 9)
            RoundedRectangle(cornerRadius: 2)
                .strokeBorder(color, lineWidth: 1.2)
                .frame(width: size.width * 0.32, height: size.height * 0.22)
                .frame(maxWidth: .infinity)
                .offset(x: 4)
        }
        .frame(width: size.width, height: size.height)
    }
}

/// Album specifications form: presets, output size, layout type, safe zone, trim and design.
struct SpecForm: View {
    @Binding var settings: AlbumSettings
    @State private var presets: [SpecPreset] = PresetLibrary.load()
    @State private var selectedPresetID: UUID?
    @State private var naming = false
    @State private var newName = ""
    @State private var message: String?

    var body: some View {
        let unit = settings.units
        let dpi = settings.dpi
        Form {
            Section {
                Picker("Preset", selection: presetSelection) {
                    Text("[New Preset]").tag(UUID?.none)
                    ForEach(presets) { Text($0.name).tag(UUID?.some($0.id)) }
                }
                HStack {
                    Button("Save Preset…") {
                        newName = presets.first { $0.id == selectedPresetID }?.name ?? ""
                        naming = true
                    }
                    Button("Delete Preset") { deletePreset() }
                        .disabled(selectedPresetID == nil)
                    Spacer()
                    Menu("Share") {
                        Button("Import Presets…") { importPresets() }
                        Button("Export Presets…") { exportPresets() }
                            .disabled(presets.isEmpty)
                    }
                    .fixedSize()
                }
            } header: {
                Text("Saved presets")
            } footer: {
                Text("Save your lab's specifications once and reuse them for every album.")
            }

            Section {
                TextField("DPI", value: $settings.dpi, format: .number)
                Picker("Units", selection: $settings.units) {
                    ForEach(LengthUnit.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
            }

            Section {
                LengthField(label: "Spread width", inches: Binding(
                    get: { settings.outputWidth },
                    set: { settings.pageWidth = max(($0 - 2 * settings.trimOuter) / 2, 0.1) }), unit: unit, dpi: dpi)
                LengthField(label: "Spread height", inches: Binding(
                    get: { settings.outputHeight },
                    set: { settings.pageHeight = max($0 - 2 * settings.trimTopBottom, 0.1) }), unit: unit, dpi: dpi)
                LabeledContent("Finished page (after trim)",
                               value: "\(unit.format(settings.pageWidth, dpi: dpi)) × \(unit.format(settings.pageHeight, dpi: dpi))")
            } header: {
                Text("Output dimensions")
            } footer: {
                Text("The size of each exported spread file, trim included.")
            }

            Section("Layout type") {
                Picker("Starts with", selection: $settings.startsWith) {
                    ForEach(SpreadEnd.allCases) { Text($0.title).tag($0) }
                }
                Picker("Ends with", selection: $settings.endsWith) {
                    ForEach(SpreadEnd.allCases) { Text($0.title).tag($0) }
                }
                Toggle("Include full spread layouts (photos across the fold)", isOn: Binding(
                    get: { !settings.avoidGutter },
                    set: { settings.avoidGutter = !$0 }))
            }

            Section {
                LengthField(label: "Left/right", inches: $settings.safeOuter, unit: unit, dpi: dpi)
                LengthField(label: "Top/bottom", inches: $settings.safeTopBottom, unit: unit, dpi: dpi)
                LengthField(label: "Inside", inches: $settings.safeInside, unit: unit, dpi: dpi)
            } header: {
                Text("Safe zone")
            } footer: {
                Text("Photos are kept at least this far inside the trim line. \"Inside\" is next to the fold.")
            }

            Section {
                LengthField(label: "Left/right", inches: $settings.trimOuter, unit: unit, dpi: dpi)
                LengthField(label: "Top/bottom", inches: $settings.trimTopBottom, unit: unit, dpi: dpi)
                LengthField(label: "Inside", inches: $settings.trimInside, unit: unit, dpi: dpi)
            } header: {
                Text("Trim")
            } footer: {
                Text("The edge the lab cuts off. Photos touching the edge are extended over it. Inside trim is lost in the binding.")
            }

            Section {
                Toggle("Fill the whole spread (edge to edge)", isOn: $settings.fillSpread)
                LengthField(label: "Space between photos", inches: $settings.gap, unit: unit, dpi: dpi)
                    .disabled(settings.fillSpread)
                Stepper("Photos per spread (Auto Design): \(settings.photosPerSpread)",
                        value: $settings.photosPerSpread, in: 1...Spread.maxPhotos)
                ColorPicker("Background color", selection: colorBinding, supportsOpacity: false)
                Picker("Color profile", selection: $settings.colorProfile) {
                    ForEach(ColorProfile.allCases) { Text($0.title).tag($0) }
                }
                let (w, h) = Exporter.pixelSize(settings.sanitized())
                LabeledContent("Exported spread", value: "\(w) × \(h) px, \(settings.colorProfile.title) JPEG")
            } header: {
                Text("Design")
            } footer: {
                if settings.fillSpread {
                    Text("Photos cover the whole spread with no margins or gaps, and are cropped to fill. Photos at the edges run over the trim.")
                }
            }
        }
        .formStyle(.grouped)
        .alert("Save Preset", isPresented: $naming) {
            TextField("Name", text: $newName)
            Button("Save") { savePreset() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("For example: \"My Lab 30×30 cm\". A preset with the same name is replaced.")
        }
        .alert("Presets", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: {
            Text(message ?? "")
        }
    }

    private var presetSelection: Binding<UUID?> {
        Binding(
            get: { selectedPresetID },
            set: { id in
                selectedPresetID = id
                if let preset = presets.first(where: { $0.id == id }) { settings = preset.settings }
            })
    }

    private var colorBinding: Binding<Color> {
        Binding(
            get: { Color(cgColor: settings.background.cgColor) },
            set: { color in
                if let c = NSColor(color).usingColorSpace(.sRGB) {
                    settings.background = RGBColor(r: c.redComponent, g: c.greenComponent, b: c.blueComponent)
                }
            })
    }

    private func savePreset() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let clean = settings.sanitized()
        if let i = presets.firstIndex(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
            presets[i].settings = clean
            selectedPresetID = presets[i].id
        } else {
            let preset = SpecPreset(name: name, settings: clean)
            presets.append(preset)
            selectedPresetID = preset.id
        }
        presets.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        PresetLibrary.save(presets)
    }

    private func deletePreset() {
        presets.removeAll { $0.id == selectedPresetID }
        selectedPresetID = nil
        PresetLibrary.save(presets)
    }

    private func importPresets() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let imported = try JSONDecoder().decode([SpecPreset].self, from: Data(contentsOf: url))
            for var p in imported {
                p.id = UUID()
                p.settings = p.settings.sanitized()
                if let i = presets.firstIndex(where: { $0.name == p.name }) { presets[i] = p } else { presets.append(p) }
            }
            presets.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            PresetLibrary.save(presets)
            message = "Imported \(imported.count) preset\(imported.count == 1 ? "" : "s")."
        } catch {
            message = "That file doesn't contain Spreadbook presets."
        }
    }

    private func exportPresets() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Spreadbook Presets.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            try encoder.encode(presets).write(to: url, options: .atomic)
        } catch {
            message = "Couldn't export presets: \(error.localizedDescription)"
        }
    }
}

/// A number field for a length stored in inches, shown in the chosen unit.
struct LengthField: View {
    let label: String
    @Binding var inches: Double
    let unit: LengthUnit
    let dpi: Double

    var body: some View {
        HStack(spacing: 6) {
            TextField(label, value: Binding(
                get: {
                    let v = unit.fromInches(inches, dpi: dpi)
                    return unit == .pixels ? v.rounded() : (v * 100).rounded() / 100
                },
                set: { inches = max(unit.toInches($0, dpi: dpi), 0) }),
                      format: .number.precision(.fractionLength(0...2)))
                .multilineTextAlignment(.trailing)
            Text(unit.rawValue)
                .foregroundStyle(.secondary)
                .frame(width: 22, alignment: .leading)
        }
    }
}
