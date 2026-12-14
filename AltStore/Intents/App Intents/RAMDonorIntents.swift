import AppIntents

@available(iOS 17.0, tvOS 17.0, *)
struct StartRAMDonorIntent: AppIntent {
    static var title: LocalizedStringResource = "Start RAM Donor"
    static var description = IntentDescription("Start SideStore's shared RAM Donor pool.")
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        try await MainActor.run {
            let saved = UserDefaults.standard.integer(forKey: "SideStore.RAMDonor.limitMB")
            try SideStoreRAMDonorProvider.shared.start(maximumMB: saved == 0 ? 512 : saved)
        }
        return .result()
    }
}

@available(iOS 17.0, tvOS 17.0, *)
struct StopRAMDonorIntent: AppIntent {
    static var title: LocalizedStringResource = "Stop RAM Donor"
    static var description = IntentDescription("Stop SideStore's shared RAM Donor pool.")
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        try await MainActor.run {
            try SideStoreRAMDonorProvider.shared.stop()
        }
        return .result()
    }
}
