import SwiftUI
import ReclaimShared

struct ActiveBlockView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var newDomain = ""
    @State private var showAddResult = false
    @State private var addResultMessage = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Reclaim")
                        .font(.title)
                        .fontWeight(.bold)
                    Text("ブロック中")
                        .font(.subheadline)
                        .foregroundStyle(.orange)
                        .fontWeight(.medium)
                }
                Spacer()
                Image(systemName: "lock.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)

            Divider()

            ScrollView {
                VStack(spacing: 24) {
                    // Countdown - computed client-side from endTime for smooth updates
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        countdownDisplay(at: context.date)
                    }

                    Divider()

                    // Add domain section
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ドメインを追加")
                            .font(.headline)

                        HStack(spacing: 8) {
                            TextField("example.com", text: $newDomain)
                                .textFieldStyle(.roundedBorder)
                                .onSubmit { addDomain() }

                            Button(action: addDomain) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title3)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.orange)
                            .disabled(newDomain.trimmingCharacters(in: .whitespaces).isEmpty)
                        }

                        // Preset buttons
                        HStack(spacing: 6) {
                            ForEach(DomainPreset.builtIn, id: \.name) { preset in
                                Button(preset.name) {
                                    addPreset(preset)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }

                        if showAddResult {
                            Text(addResultMessage)
                                .font(.caption)
                                .foregroundStyle(.green)
                                .transition(.opacity)
                        }
                    }

                    Divider()

                    // Blocked domains (read-only list)
                    if let status = viewModel.status {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("ブロック中のドメイン (\(status.domains.count))")
                                .font(.headline)

                            ForEach(status.domains, id: \.self) { domain in
                                HStack(spacing: 8) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.red.opacity(0.7))
                                        .font(.caption)
                                    Text(domain)
                                        .font(.system(.body, design: .monospaced))
                                    Spacer()
                                }
                            }
                        }
                    }

                    Text("このブロックは取り消せません")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                }
                .padding(24)
            }
        }
    }

    private func countdownDisplay(at date: Date) -> some View {
        VStack(spacing: 8) {
            if let status = viewModel.status, let endTime = status.endTime {
                let remaining = max(0, Int(endTime.timeIntervalSince(date)))
                Text(TimeFormatting.formatCountdown(seconds: remaining))
                    .font(.system(size: 48, weight: .bold, design: .monospaced))
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())

                Text("終了: \(endTime.formatted(date: .abbreviated, time: .shortened))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ProgressView()
            }
        }
    }

    private func addDomain() {
        let cleaned = cleanDomain(newDomain)
        guard !cleaned.isEmpty else { return }

        viewModel.addDomains([cleaned])
        showResult("\(cleaned) を追加しました")
        newDomain = ""
    }

    private func addPreset(_ preset: DomainPreset) {
        let existing = Set(viewModel.status?.domains ?? [])
        let newOnes = preset.domains.filter { !existing.contains($0) }
        guard !newOnes.isEmpty else {
            showResult("すべて追加済みです")
            return
        }
        viewModel.addDomains(newOnes)
        showResult("\(preset.name): \(newOnes.count)ドメイン追加")
    }

    private func showResult(_ message: String) {
        addResultMessage = message
        withAnimation { showAddResult = true }
        Task {
            try? await Task.sleep(for: .seconds(3))
            withAnimation { showAddResult = false }
        }
    }

    private func cleanDomain(_ input: String) -> String {
        var d = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if d.hasPrefix("http://") { d = String(d.dropFirst(7)) }
        if d.hasPrefix("https://") { d = String(d.dropFirst(8)) }
        if d.hasPrefix("www.") { d = String(d.dropFirst(4)) }
        if let slash = d.firstIndex(of: "/") { d = String(d[..<slash]) }
        return d
    }
}
