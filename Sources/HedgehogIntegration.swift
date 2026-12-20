import CryptoKit
import Foundation

/// Integrates HedgehogWSI (`masterhej/HedgehogWSI`) prebuilt patched MoltenVK
/// and opt-in DXMT async presentation configuration into CrossOver bottles.
enum HedgehogIntegration {
    static let repo = "masterhej/HedgehogWSI"

    static var installRoot: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/BottleUtility", isDirectory: true)
    }

    static var managedMoltenVKURL: URL {
        installRoot.appendingPathComponent("libMoltenVK.dylib")
    }

    private static var versionMarkerURL: URL {
        installRoot.appendingPathComponent(".moltenvk_version")
    }

    static var hasInstalledMoltenVK: Bool {
        FileManager.default.fileExists(atPath: managedMoltenVKURL.path)
    }

    static func installedMoltenVKTag() -> String {
        guard let tag = try? String(contentsOf: versionMarkerURL, encoding: .utf8)
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !tag.isEmpty else {
            return ""
        }
        return tag
    }

    static func parseSHA256Sums(_ text: String, matching filename: String) -> String? {
        for rawLine in text.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }
            let parts = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
            guard parts.count >= 2 else { continue }
            let candidateName = parts[1].hasPrefix("*") ? String(parts[1].dropFirst()) : String(parts[1])
            if candidateName == filename {
                return String(parts[0]).lowercased()
            }
        }
        return nil
    }

    static func sha256Hex(of fileURL: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try handle.read(upToCount: 1024 * 1024), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    static func installMoltenVK(
        from release: GitHubRelease,
        tempRoot: URL,
        download: (URL, URL) async throws -> Void,
        log: @escaping (String) async -> Void
    ) async throws {
        guard let dylibAsset = release.assets.first(where: {
            $0.name.hasPrefix("libMoltenVK-") && $0.name.hasSuffix("-macos-universal.dylib")
        }) else {
            throw BottleUtilityError.message("Could not locate universal libMoltenVK dylib in HedgehogWSI \(release.tagName).")
        }

        let fm = FileManager.default
        let stagingURL = tempRoot.appendingPathComponent(dylibAsset.name)
        await log("Downloading HedgehogWSI MoltenVK \(release.tagName) (\(dylibAsset.name))...")
        try await download(dylibAsset.browserDownloadURL, stagingURL)

        if let sumsAsset = release.assets.first(where: { $0.name == "SHA256SUMS.txt" }) {
            let sumsURL = tempRoot.appendingPathComponent("SHA256SUMS.txt")
            try await download(sumsAsset.browserDownloadURL, sumsURL)
            let sumsText = try String(contentsOf: sumsURL, encoding: .utf8)
            guard let expectedHash = parseSHA256Sums(sumsText, matching: dylibAsset.name) else {
                throw BottleUtilityError.message("SHA-256 entry for \(dylibAsset.name) not found in SHA256SUMS.txt.")
            }
            let actualHash = try sha256Hex(of: stagingURL)
            guard actualHash == expectedHash else {
                throw BottleUtilityError.message("SHA-256 mismatch for \(dylibAsset.name) (expected \(expectedHash.prefix(12))…, got \(actualHash.prefix(12))…).")
            }
            await log("Verified SHA-256 checksum for \(dylibAsset.name).")
        } else {
            await log("Warning: SHA256SUMS.txt not present in \(release.tagName); skipping checksum verification.")
        }

        try fm.createDirectory(at: installRoot, withIntermediateDirectories: true)
        if fm.fileExists(atPath: managedMoltenVKURL.path) {
            try fm.removeItem(at: managedMoltenVKURL)
        }
        try fm.copyItem(at: stagingURL, to: managedMoltenVKURL)
        _ = try? BottleUtilityViewModel.runTool("/usr/bin/xattr", arguments: ["-c", managedMoltenVKURL.path])
        try? release.tagName.write(to: versionMarkerURL, atomically: true, encoding: .utf8)
    }

    static func removeMoltenVK(bottlesPath: String) throws {
        let fm = FileManager.default
        let mvkPath = managedMoltenVKURL.path
        if fm.fileExists(atPath: mvkPath) {
            try fm.removeItem(at: managedMoltenVKURL)
        }
        if fm.fileExists(atPath: versionMarkerURL.path) {
            try? fm.removeItem(at: versionMarkerURL)
        }
        for confURL in BottleUtilityViewModel.bottleConfURLs(in: bottlesPath) {
            let existing = (try? String(contentsOf: confURL, encoding: .utf8)) ?? ""
            if existing.contains(mvkPath) {
                try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: "MVK_CONFIG_DECOUPLED_PRESENTATION", value: nil)
                try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: "CX_LIBVULKAN", value: nil)
            }
        }
    }
}
