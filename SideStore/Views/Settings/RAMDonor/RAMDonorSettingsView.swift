import SwiftUI

struct SideStoreRAMDonorSettingsView: View {
    @ObservedObject private var provider = SideStoreRAMDonorProvider.shared
    @State private var limitMB = Double(max(64, UserDefaults.standard.integer(forKey: "SideStore.RAMDonor.limitMB") == 0
                                             ? 512 : UserDefaults.standard.integer(forKey: "SideStore.RAMDonor.limitMB")))
    @State private var errorMessage: String?
    @State private var isErrorPresented = false

    var body: some View {
        Form {
            Section {
                HStack(spacing: 12) {
                    Image(systemName: "memorychip.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(.blue)
                        .frame(width: 44, height: 44)
                        .background(.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("RAM Donor Provider").font(.headline)
                        Text(provider.statusText).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Circle()
                        .fill(provider.enabled ? Color.green : Color.gray)
                        .frame(width: 9, height: 9)
                }
                .padding(.vertical, 4)
            }

            Section(header: Text("Shared pool")) {
                HStack {
                    Text("Pool limit")
                    Spacer()
                    Text("\(Int(limitMB)) MB")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Slider(value: $limitMB, in: 64...2048, step: 64)
                    .disabled(provider.enabled)
                Text("Choose the maximum shared backing size. The pool is available to Helix only when both apps have the same signed App Group.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                if provider.enabled {
                    Label("\(provider.allocatedMB) MB shared pool", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Button(role: .destructive) {
                        run { try provider.stop() }
                    } label: {
                        Label("Stop RAM Donor", systemImage: "stop.fill")
                    }
                } else {
                    Button {
                        run { try provider.start(maximumMB: Int(limitMB)) }
                    } label: {
                        Label("Start RAM Donor", systemImage: "play.fill")
                    }
                    .disabled(provider.enabled)
                }
            }

            Section(header: Text("Provider diagnostics")) {
                LabeledContent("Status", value: provider.statusText)
                LabeledContent("Pool", value: provider.enabled ? "\(provider.allocatedMB) MB" : "—")
                LabeledContent("Transport", value: "App Group shared mapping")
            }

            Section {
                Text("iOS controls physical memory and may reclaim file-backed pages under pressure. This shared pool is not a guarantee of extra physical RAM; Helix must map it and a compatible guest allocator must use it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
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

    private func run(_ operation: () throws -> Void) {
        do {
            try operation()
        } catch {
            errorMessage = error.localizedDescription
            isErrorPresented = true
        }
    }
}
