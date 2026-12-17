import Foundation

// Which system versions Placard can run on, and which sandbox-escape
// route PosterBoard access uses there.
//
// Two escapes grant access to PosterBoard's container:
// - worse_query (containermanager App Group query), supported on
//   iOS 26.x and 27.0–27.3 beta 1. Apple patched it in 27.3 beta 2
//   (build 24C5049d, CVE-2026-132413), so it must not be used there.
// - hotd0g (siriactionsd bookmark resolution), which still works on
//   27.3 beta 2, the 27.3 RC, and later builds at time of writing.
//
// The build number matters within 27.3: beta 1 (24C5037i) is the last
// worse_query build, while beta 2 and the RC renumber the train
// (24C5049d, then 24C65), so "27.3 and not beta 1" is the patched test
// rather than a numeric build comparison.

// Pure version checks, deliberately nonisolated: the access layer calls
// them from background discovery, while the UI calls them on the main
// actor. The project defaults declarations to MainActor isolation.
enum SystemCompatibility {
    nonisolated static var isSupported: Bool {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26
    }

    nonisolated static var buildVersion: String {
        var size = 0
        guard sysctlbyname("kern.osversion", nil, &size, nil, 0) == 0, size > 0 else {
            return ""
        }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("kern.osversion", &buffer, &size, nil, 0) == 0 else {
            return ""
        }
        return String(cString: buffer)
    }

    /// True where worse_query no longer works and hotd0g must be used.
    nonisolated static var worseQueryPatched: Bool {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        if version.majorVersion > 27 { return true }
        guard version.majorVersion == 27 else { return false }
        if version.minorVersion > 3 { return true }
        if version.minorVersion < 3 { return false }
        // 27.3.x: only beta 1 predates the patch.
        return buildVersion != "24C5037i"
    }

    nonisolated static var supportedRangeDescription: String {
        String(localized: "iOS/iPadOS 26.0 or later")
    }

    nonisolated struct BundleIdentifierMismatch: Sendable, Equatable {
        let bundleID: String
        let signedAppID: String
        let isWildcard: Bool
    }

    /// Returns non-nil when the signed `application-identifier` does not
    /// explicitly match `Bundle.main.bundleIdentifier`. Both `fileproviderd`
    /// (the folder picker) and `siriactionsd` (hotd0g) reject mismatched or
    /// wildcard signatures.
    nonisolated static var bundleIdentifierMismatch: BundleIdentifierMismatch? {
        guard let bundleID = Bundle.main.bundleIdentifier, !bundleID.isEmpty,
              let rawAppID = GestaltAppGroupResolver.signedApplicationIdentifier(),
              let dot = rawAppID.firstIndex(of: ".") else {
            return nil
        }
        let signedAppID = String(rawAppID[rawAppID.index(after: dot)...])
        guard !signedAppID.isEmpty else { return nil }
        if signedAppID == "*" || signedAppID.hasSuffix(".*") {
            return BundleIdentifierMismatch(bundleID: bundleID, signedAppID: signedAppID, isWildcard: true)
        }
        if signedAppID != bundleID {
            return BundleIdentifierMismatch(bundleID: bundleID, signedAppID: signedAppID, isWildcard: false)
        }
        return nil
    }
}
