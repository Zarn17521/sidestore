//
//  PrepareAppExtensionBundleIDsOperation.swift
//  SideStore
//
//  Created by Magesh K on 01/08/26.
//  Copyright © 2026 AltStore. All rights reserved.
//

import Foundation

final class PrepareAppExtensionBundleIDsOperation: BasePipelineOperation<InstallAppOperationContext, Void>, @unchecked Sendable {
    override func execute(parentProgress: Progress?) async throws {
        let startTime = CFAbsoluteTimeGetCurrent()
        debugLog("[PrepareAppExtensionBundleIDsOperation] execute() started")
        defer {
            let elapsed = CFAbsoluteTimeGetCurrent() - startTime
            debugLog("[PrepareAppExtensionBundleIDsOperation] execute() took: \(String(format: "%.3fs", elapsed))")
        }
        try await super.executePreconditionCheck(parentProgress: parentProgress)
        
        if self.context.useMainProfile {
            // The provisioning profile dictionary is keyed by the effective (possibly
            // customized) bundle identifier, not the original source bundle identifier.
            if let appBundle = self.context.targetAppBundle,
               let profile = self.context.provisioningProfiles?[self.context.targetBundleIdentifier] {
                var appexBundleIds: [String: String] = [:]
                for appex in appBundle.appExtensions {
                    // ResignAppOperation looks up this map using the extension ID after
                    // it has been rewritten to targetBundleIdentifier. Keep the lookup
                    // key and signed value separate: the value uses the profile's
                    // actual parent ID (which may include the team suffix).
                    let targetExtensionBundleID = appex.bundleIdentifier.replacingOccurrences(
                        of: appBundle.bundleIdentifier,
                        with: self.context.targetBundleIdentifier
                    )
                    let signedExtensionBundleID = appex.bundleIdentifier.replacingOccurrences(
                        of: appBundle.bundleIdentifier,
                        with: profile.bundleIdentifier
                    )
                    appexBundleIds[targetExtensionBundleID] = signedExtensionBundleID
                }
                self.context.appexBundleIds = appexBundleIds
            }
        }
        self.setProgress(100)
    }
}
