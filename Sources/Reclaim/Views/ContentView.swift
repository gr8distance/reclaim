import SwiftUI

struct ContentView: View {
    @EnvironmentObject var viewModel: AppViewModel

    var body: some View {
        Group {
            if !viewModel.isDaemonConnected {
                DaemonNotFoundView()
            } else if viewModel.isBlocking {
                ActiveBlockView()
            } else {
                SetupView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.isDaemonConnected)
        .animation(.easeInOut(duration: 0.3), value: viewModel.isBlocking)
        .onAppear {
            viewModel.connect()
        }
    }
}

struct DaemonNotFoundView: View {
    @EnvironmentObject var viewModel: AppViewModel

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "shield.slash")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("Reclaim デーモンが見つかりません")
                .font(.title2)
                .fontWeight(.semibold)

            VStack(alignment: .leading, spacing: 8) {
                Text("ターミナルで以下を実行してください:")
                    .foregroundStyle(.secondary)

                Text("cd \(getProjectPath()) && sudo ./Scripts/install.sh")
                    .font(.system(.body, design: .monospaced))
                    .padding(12)
                    .background(Color(.textBackgroundColor))
                    .cornerRadius(8)
                    .textSelection(.enabled)
            }

            Button("再接続") {
                viewModel.connect()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(40)
    }

    private func getProjectPath() -> String {
        // Best effort to show the project path
        if let path = Bundle.main.bundlePath.components(separatedBy: "/.build").first {
            return path
        }
        return "~/dev/reclaim"
    }
}
