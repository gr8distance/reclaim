import SwiftUI
import ReclaimShared

enum TimerMode: String, CaseIterable {
    case hours = "時間指定"
    case calendar = "日時指定"
}

struct SetupView: View {
    @EnvironmentObject var viewModel: AppViewModel

    @State private var timerMode: TimerMode = .hours
    @State private var hours: Int = 24
    @State private var endDate: Date = Date().addingTimeInterval(24 * 3600)
    @State private var domains: [String] = []
    @State private var showConfirmation = false
    @State private var showImporter = false
    @State private var showExporter = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Reclaim")
                        .font(.title)
                        .fontWeight(.bold)
                    Text("集中を取り戻す")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)

            Divider()

            ScrollView {
                VStack(spacing: 24) {
                    // Timer Section
                    timerSection

                    Divider()

                    // Domain List Section
                    DomainListView(domains: $domains, isEditable: .constant(true))

                    // Error message
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
                .padding(24)
            }

            Divider()

            // Start Button
            HStack {
                Spacer()
                Button(action: { showConfirmation = true }) {
                    Label("ブロック開始", systemImage: "lock.fill")
                        .frame(minWidth: 140)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .controlSize(.large)
                .disabled(domains.isEmpty)
            }
            .padding(16)
        }
        .onAppear {
            domains = viewModel.loadSavedDomains()
        }
        .onChange(of: domains) { _, newValue in
            viewModel.saveDomains(newValue)
        }
        .alert("ブロックを開始しますか？", isPresented: $showConfirmation) {
            Button("キャンセル", role: .cancel) {}
            Button("開始する（取消不可）", role: .destructive) {
                startBlock()
            }
        } message: {
            Text("この操作は取り消せません。\(domains.count)個のドメインを\(durationDescription)ブロックします。")
        }
    }

    // MARK: - Timer Section

    private var timerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ブロック期間")
                .font(.headline)

            Picker("", selection: $timerMode) {
                ForEach(TimerMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            switch timerMode {
            case .hours:
                hoursInput
            case .calendar:
                calendarInput
            }
        }
    }

    private var hoursInput: some View {
        HStack(spacing: 16) {
            Text("ブロック時間:")
                .foregroundStyle(.secondary)

            TextField("", value: $hours, format: .number)
                .textFieldStyle(.roundedBorder)
                .frame(width: 80)
                .onChange(of: hours) { _, newValue in
                    hours = max(1, min(ReclaimConstants.maxTimerHours, newValue))
                }

            Text("時間")
                .foregroundStyle(.secondary)

            Stepper("", value: $hours, in: 1...ReclaimConstants.maxTimerHours)
                .labelsHidden()
        }
    }

    private var calendarInput: some View {
        DatePicker(
            "ブロック終了:",
            selection: $endDate,
            in: Date().addingTimeInterval(3600)...Date().addingTimeInterval(TimeInterval(ReclaimConstants.maxTimerSeconds)),
            displayedComponents: [.date, .hourAndMinute]
        )
    }

    // MARK: - Actions

    private var durationSeconds: Int {
        switch timerMode {
        case .hours:
            return hours * 3600
        case .calendar:
            return max(3600, Int(endDate.timeIntervalSinceNow))
        }
    }

    private var durationDescription: String {
        TimeFormatting.formatDuration(seconds: durationSeconds)
    }

    private func startBlock() {
        viewModel.startBlock(domains: domains, durationSeconds: durationSeconds)
    }
}
