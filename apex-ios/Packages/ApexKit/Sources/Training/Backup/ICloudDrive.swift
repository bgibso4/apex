import Foundation

/// APEX's own folder in iCloud Drive (issue 224, Ben's pick A): its container's Documents, which the Files app
/// shows under the app's name. The one place the app names iCloud Drive. APEX and APEX Dev each have their own
/// container (`iCloud.com.cadre.apex`, `iCloud.com.cadre.apex.dev`: the entitlements, from the bundle id), and the
/// app asks for its first, so neither can reach the other's.
public nonisolated enum ICloudDrive {
    /// The copies in APEX's iCloud Drive folder.
    public static let destination = FolderDestination(folder: documents)

    /// Never on the main thread: the first ask for the container can take a while (Apple's documentation).
    private static func documents() throws -> URL {
        guard FileManager.default.ubiquityIdentityToken != nil,
            let container = FileManager.default.url(forUbiquityContainerIdentifier: nil)
        else { throw BackupFailure.iCloudUnavailable }
        return container.appending(path: "Documents", directoryHint: .isDirectory)
    }
}
