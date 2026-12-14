import Foundation
import Combine
import Darwin

@MainActor
final class SideStoreRAMDonorProvider: ObservableObject {
    static let shared = SideStoreRAMDonorProvider()

    struct Snapshot: Codable {
        var version: Int = 1
        var enabled: Bool
        var allocatedMB: Int
        var processID: Int32
        var updatedAt: Date
        var poolFile: String = "pool.bin"
    }

    @Published private(set) var enabled = false
    @Published private(set) var allocatedMB = 0
    @Published private(set) var statusText = "Provider stopped"

    private var fileDescriptor: Int32 = -1
    private var mapping: UnsafeMutableRawPointer?
    private var mappedLength = 0

    private init() {
        refresh()
    }

    private var appGroupDirectory: URL? {
        guard let identifier = Bundle.main.object(forInfoDictionaryKey: "RAMDonorAppGroupIdentifier") as? String,
              !identifier.isEmpty else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }

    private var donorDirectory: URL? {
        appGroupDirectory?.appendingPathComponent("RAMDonor", isDirectory: true)
    }

    private func writeSnapshot(_ snapshot: Snapshot) throws {
        guard let directory = donorDirectory else {
            throw NSError(domain: "SideStoreRAMDonor", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "The RAM Donor App Group is not available."])
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: directory.appendingPathComponent("provider.json"), options: .atomic)
    }

    func refresh() {
        guard let directory = donorDirectory,
              let data = try? Data(contentsOf: directory.appendingPathComponent("provider.json")),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            enabled = false
            allocatedMB = 0
            statusText = "Provider stopped"
            return
        }

        let processAlive: Bool
        if snapshot.processID > 0 {
            processAlive = kill(snapshot.processID, 0) == 0 || errno == EPERM
        } else {
            processAlive = false
        }

        let poolURL = directory.appendingPathComponent(snapshot.poolFile)
        enabled = snapshot.enabled && FileManager.default.fileExists(atPath: poolURL.path)
        allocatedMB = enabled ? snapshot.allocatedMB : 0
        statusText = enabled ? (processAlive ? "Provider active" : "Shared backing available") : "Provider unavailable"
    }

    func start(maximumMB: Int) throws {
        let limit = min(max(maximumMB, 64), 2048)
        guard let directory = donorDirectory else {
            throw NSError(domain: "SideStoreRAMDonor", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "The RAM Donor App Group is not available."])
        }

        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let poolFile = "pool-\\(UUID().uuidString).bin"
        let poolURL = directory.appendingPathComponent(poolFile)
        let descriptor = open(poolURL.path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
        }

        let length = limit * 1024 * 1024
        guard ftruncate(descriptor, off_t(length)) == 0 else {
            let code = errno
            close(descriptor)
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(code))
        }

        let region = mmap(nil, length, PROT_READ | PROT_WRITE, MAP_SHARED, descriptor, 0)
        guard region != MAP_FAILED else {
            let code = errno
            close(descriptor)
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(code))
        }

        // Touch every page so the shared backing is populated before Helix maps it.
        memset(region, 0, length)
        _ = msync(region, length, MS_SYNC)

        if let oldMapping = mapping, mappedLength > 0 {
            munmap(oldMapping, mappedLength)
        }
        if fileDescriptor >= 0 { close(fileDescriptor) }

        mapping = region
        mappedLength = length
        fileDescriptor = descriptor
        do {
            try writeSnapshot(Snapshot(enabled: true, allocatedMB: limit,
                                       processID: getpid(), updatedAt: Date(), poolFile: poolFile))
        } catch {
            munmap(region, length)
            close(descriptor)
            mapping = nil
            mappedLength = 0
            fileDescriptor = -1
            throw error
        }
        enabled = true
        allocatedMB = limit
        statusText = "Shared pool ready"
        UserDefaults.standard.set(limit, forKey: "SideStore.RAMDonor.limitMB")
    }

    func stop() throws {
        try writeSnapshot(Snapshot(enabled: false, allocatedMB: 0,
                                   processID: getpid(), updatedAt: Date()))
        if let region = mapping, mappedLength > 0 {
            munmap(region, mappedLength)
        }
        mapping = nil
        mappedLength = 0
        if fileDescriptor >= 0 { close(fileDescriptor) }
        fileDescriptor = -1
        enabled = false
        allocatedMB = 0
        statusText = "Provider stopped"
    }

    func toggle() throws {
        if enabled {
            try stop()
        } else {
            let saved = UserDefaults.standard.integer(forKey: "SideStore.RAMDonor.limitMB")
            try start(maximumMB: saved == 0 ? 512 : saved)
        }
    }
}
