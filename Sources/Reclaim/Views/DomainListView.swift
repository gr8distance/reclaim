import SwiftUI
import ReclaimShared

struct DomainListView: View {
    @Binding var domains: [String]
    @Binding var isEditable: Bool

    @State private var newDomain: String = ""
    @State private var showImporter = false
    @State private var showExporter = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("ブロック対象ドメイン")
                    .font(.headline)
                Spacer()
                Text("\(domains.count)件")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }

            // Presets
            if isEditable {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(DomainPreset.builtIn, id: \.name) { preset in
                            Button(action: { addPreset(preset) }) {
                                Text(preset.name)
                                    .font(.caption)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }
            }

            // Add domain
            if isEditable {
                HStack {
                    TextField("ドメインを追加 (例: youtube.com)", text: $newDomain)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { addDomain() }

                    Button(action: addDomain) {
                        Image(systemName: "plus.circle.fill")
                    }
                    .disabled(newDomain.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }

            // Domain list
            if domains.isEmpty {
                Text("ドメインが追加されていません")
                    .foregroundStyle(.secondary)
                    .font(.caption)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(domains, id: \.self) { domain in
                            HStack {
                                Image(systemName: "globe")
                                    .foregroundStyle(.secondary)
                                    .font(.caption)
                                Text(domain)
                                    .font(.system(.body, design: .monospaced))
                                Spacer()
                                if isEditable {
                                    Button(action: { removeDomain(domain) }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                        }
                    }
                }
                .frame(maxHeight: 200)
                .background(Color(.textBackgroundColor).opacity(0.5))
                .cornerRadius(8)
            }

            // Import/Export
            if isEditable {
                HStack {
                    Button("インポート") { showImporter = true }
                        .controlSize(.small)
                    Button("エクスポート") { showExporter = true }
                        .controlSize(.small)
                        .disabled(domains.isEmpty)
                    Spacer()
                    if !domains.isEmpty {
                        Button("すべて削除", role: .destructive) {
                            domains.removeAll()
                        }
                        .controlSize(.small)
                    }
                }
                .font(.caption)
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            importDomains(result)
        }
        .fileExporter(
            isPresented: $showExporter,
            document: DomainListDocument(domains: domains),
            contentType: .json,
            defaultFilename: "reclaim-domains.json"
        ) { _ in }
    }

    // MARK: - Actions

    private func addDomain() {
        let domain = newDomain
            .trimmingCharacters(in: .whitespaces)
            .lowercased()
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .components(separatedBy: "/").first ?? ""

        guard !domain.isEmpty, domain.contains("."), !domains.contains(domain) else {
            newDomain = ""
            return
        }
        domains.append(domain)
        newDomain = ""
    }

    private func removeDomain(_ domain: String) {
        domains.removeAll { $0 == domain }
    }

    private func addPreset(_ preset: DomainPreset) {
        for domain in preset.domains {
            if !domains.contains(domain) {
                domains.append(domain)
            }
        }
    }

    private func importDomains(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        guard let data = try? Data(contentsOf: url),
              let imported = try? JSONDecoder().decode(DomainExport.self, from: data) else { return }

        for domain in imported.domains {
            if !domains.contains(domain) {
                domains.append(domain)
            }
        }
    }
}

// MARK: - Import/Export Types

struct DomainExport: Codable {
    var domains: [String]
}

import UniformTypeIdentifiers

struct DomainListDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var domains: [String]

    init(domains: [String]) {
        self.domains = domains
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let export = try JSONDecoder().decode(DomainExport.self, from: data)
        self.domains = export.domains
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let export = DomainExport(domains: domains)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(export)
        return FileWrapper(regularFileWithContents: data)
    }
}
