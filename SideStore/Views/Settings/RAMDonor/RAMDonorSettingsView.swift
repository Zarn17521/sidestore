import SwiftUI

struct SideStoreRAMDonorSettingsView: View {
    @ObservedObject private var provider = SideStoreRAMDonorProvider.shared
    @State private var limitMB = Double(max(64, UserDefaults.standard.integer(forKey: "SideStore.RAMDonor.limitMB") == 0
                                             ? 512 : UserDefaults.standard.integer(forKey: "SideStore.RAMDonor.limitMB")))
    @State private var errorMessage: String?
    @State private var isErrorPresented = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: "memorychip.fill")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(.blue)
                            .frame(width: 44, height: 44)
                            .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("RAM Donor Provider").font(.headline)
                            Text(provider.statusText).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Circle()
                            .fill(provider.enabled ? Color.green : Color.gray)
                            .frame(width: 9, height: 9)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 12) {
                    Text("SHARED POOL")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    HStack {
                        Text("Pool limit")
                        Spacer()
                        Text("\(Int(limitMB)) MB")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $limitMB, in: 64...2048, step: 64)
                        .disabled(provider.enabled)
                    Text("Choose the maximum shared backing size. Helix can access it only when both apps have the same signed App Group.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 12) {
                    Text("PROVIDER CONTROL")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    SwiftUI.Label(
                        provider.enabled ? "\(provider.allocatedMB) MB shared pool" : "Provider stopped",
                        systemImage: provider.enabled ? "checkmark.circle.fill" : "pause.circle"
                    )
                    .foregroundStyle(provider.enabled ? .green : .secondary)
                    SwiftUI.Button {
                        run {
                            if provider.enabled {
                                try provider.stop()
                            } else {
                                try provider.start(maximumMB: Int(limitMB))
                            }
                        }
                    } label: {
                        SwiftUI.Label(
                            provider.enabled ? "Stop RAM Donor" : "Start RAM Donor",
                            systemImage: provider.enabled ? "stop.fill" : "play.fill"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SwiftUI.BorderedProminentButtonStyle())
                    .tint(provider.enabled ? .red : .accentColor)
                }
                .padding()
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 10) {
                    Text("PROVIDER DIAGNOSTICS")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    diagnosticRow("Status", value: provider.statusText)
                    diagnosticRow("Pool", value: provider.enabled ? "\(provider.allocatedMB) MB" : "—")
                    diagnosticRow("Transport", value: "App Group shared mapping")
                }
                .padding()
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))

                Text("iOS controls physical memory and may reclaim file-backed pages under pressure. This shared pool is not guaranteed extra physical RAM. Helix must map it, and a compatible guest allocator must explicitly use it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            .padding()
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("RAM Donor")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { provider.refresh() }
        .alert(isPresented: $isErrorPresented) {
            Alert(
                title: Text("RAM Donor"),
                message: Text(errorMessage ?? "Unknown error"),
                dismissButton: .default(Text("OK")) {
                    errorMessage = nil
                }
            )
        }
    }

    private func diagnosticRow(_ title: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 12)
            Text(value)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(.primary)
        }
        .font(.subheadline)
    }

    private func run(_ operation: () throws -> Void) {
        do {
            try operation()
        } catch {
            errorMessage = error.localizedDescription
            isErrorPresented = true
        }
    }
}
