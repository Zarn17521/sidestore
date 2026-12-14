//
//  AppShortcuts.swift
//  AltStore
//
//  Created by Riley Testut on 8/23/22.
//  Copyright © 2022 Riley Testut. All rights reserved.
//

import AppIntents

@available(iOS 17, tvOS 17, *)
public struct ShortcutsProvider: AppShortcutsProvider
{
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: RefreshAllAppsIntent(),
                    phrases: [
                        "Refresh \(.applicationName)",
                        "Refresh \(.applicationName) apps",
                        "Refresh my \(.applicationName) apps",
                        "Refresh apps with \(.applicationName)",
                    ],
                    shortTitle: "Refresh All Apps",
                    systemImageName: "arrow.triangle.2.circlepath")

        AppShortcut(intent: InstallIPAIntent(),
                    phrases: [
                        "Install IPA with \(.applicationName)",
                        "Install an IPA with \(.applicationName)",
                    ],
                    shortTitle: "Install IPA",
                    systemImageName: "square.and.arrow.down")

        AppShortcut(intent: StartRAMDonorIntent(),
                    phrases: [
                        "Start RAM Donor in \\(.applicationName)",
                        "Start shared memory with \\(.applicationName)",
                    ],
                    shortTitle: "Start RAM Donor",
                    systemImageName: "memorychip.fill")

        AppShortcut(intent: StopRAMDonorIntent(),
                    phrases: [
                        "Stop RAM Donor in \\(.applicationName)",
                    ],
                    shortTitle: "Stop RAM Donor",
                    systemImageName: "memorychip")
    }
    
    public static var shortcutTileColor: ShortcutTileColor {
        return .teal
    }
}
