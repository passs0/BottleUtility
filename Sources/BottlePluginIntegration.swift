import CryptoKit
import Foundation
import Metal

/// Manages optional, MIT-licensed macOS host dylib plugins (`woahitsraj/notproton-audio`
/// and `MRFOX1230/ue5-d3dmetal-apple7`) injected into CrossOver bottles via `DYLD_INSERT_LIBRARIES`.
enum BottlePluginIntegration {
    struct PluginSpec {
        let id: String
        let displayName: String
        let repo: String
        let zipAssetName: String
        let sha256AssetName: String?
        let dylibName: String
        let versionMarkerName: String
    }

    static let audioFollow = PluginSpec(
        id: "audio-follow",
        displayName: "NotProton Audio",
        repo: "woahitsraj/notproton-audio",
        zipAssetName: "NotProton-Audio.zip",
        sha256AssetName: "NotProton-Audio.zip.sha256",
        dylibName: "NotProtonAudio.dylib",
        versionMarkerName: ".notproton_audio_version"
    )

    static let ue5Apple7 = PluginSpec(
        id: "ue5-apple7",
        displayName: "UE5 Nanite Apple7 (M1) Bridge",
        repo: "MRFOX1230/ue5-d3dmetal-apple7",
        zipAssetName: "UE5-D3DMetal-Apple7-macOS.zip",
        sha256AssetName: nil,
        dylibName: "ue5-d3dmetal-apple7.dylib",
        versionMarkerName: ".ue5_apple7_version"
    )

    static let clamshellFixDylibName = "ClamshellFix.dylib"

    static var clamshellFixDestURL: URL {
        installRoot.appendingPathComponent(clamshellFixDylibName)
    }

    static func installBundledClamshellFix() throws {
        guard let bundledURL = Bundle.main.url(forResource: "ClamshellFix", withExtension: "dylib") else {
            throw BottleUtilityError.message("ClamshellFix.dylib is missing from the Bottle Utility app bundle.")
        }
        let fm = FileManager.default
        try fm.createDirectory(at: installRoot, withIntermediateDirectories: true)
        if fm.fileExists(atPath: clamshellFixDestURL.path) {
            try fm.removeItem(at: clamshellFixDestURL)
        }
        try fm.copyItem(at: bundledURL, to: clamshellFixDestURL)
        _ = try? BottleUtilityViewModel.runTool("/usr/bin/xattr", arguments: ["-c", clamshellFixDestURL.path])
        _ = try? BottleUtilityViewModel.runTool("/usr/bin/codesign", arguments: ["--force", "--sign", "-", clamshellFixDestURL.path])
    }

    static var installRoot: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/BottleUtility", isDirectory: true)
    }

    /// True when the system's default Metal GPU is an Apple7 (M1-series) GPU lacking Apple8+ hardware 64-bit atomics.
    static var isApple7GPU: Bool {
        guard let device = MTLCreateSystemDefaultDevice() else { return false }
        return device.supportsFamily(.apple7) && !device.supportsFamily(.apple8)
    }

    static func dylibURL(for plugin: PluginSpec) -> URL {
        installRoot.appendingPathComponent(plugin.dylibName)
    }

    static func versionMarkerURL(for plugin: PluginSpec) -> URL {
        installRoot.appendingPathComponent(plugin.versionMarkerName)
    }

    static func isInstalled(_ plugin: PluginSpec) -> Bool {
        FileManager.default.fileExists(atPath: dylibURL(for: plugin).path)
    }

    static func installedTag(for plugin: PluginSpec) -> String {
        guard let tag = try? String(contentsOf: versionMarkerURL(for: plugin), encoding: .utf8)
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !tag.isEmpty else {
            return ""
        }
        return tag
    }

    static func versionDisplay(
        for plugin: PluginSpec,
        installed: Bool,
        installedTag: String,
        latestTag: String?,
        needsUpdate: Bool
    ) -> String {
        if installed {
            if installedTag.isEmpty {
                if let latestTag {
                    return "Installed (v\(ComponentStatus.normalizeTag(latestTag)) available)"
                }
                return "Installed"
            }
            let displayTag = "v\(ComponentStatus.normalizeTag(installedTag))"
            if needsUpdate, let latestTag {
                return "\(displayTag) (v\(ComponentStatus.normalizeTag(latestTag)) available)"
            }
            return displayTag
        }
        if let latestTag {
            return "Not Installed (v\(ComponentStatus.normalizeTag(latestTag)) available)"
        }
        return "Not Installed"
    }

    static func install(
        _ plugin: PluginSpec,
        from release: GitHubRelease,
        tempRoot: URL,
        download: (URL, URL) async throws -> Void,
        log: @escaping (String) async -> Void
    ) async throws {
        guard let zipAsset = release.assets.first(where: { $0.name == plugin.zipAssetName }) else {
            throw BottleUtilityError.message("Could not locate \(plugin.zipAssetName) in \(plugin.repo) \(release.tagName).")
        }

        let fm = FileManager.default
        let archiveURL = tempRoot.appendingPathComponent("\(plugin.id)-\(zipAsset.name)")
        let extractDir = tempRoot.appendingPathComponent("\(plugin.id)-extract", isDirectory: true)
        try fm.createDirectory(at: extractDir, withIntermediateDirectories: true)

        await log("Downloading \(plugin.displayName) \(release.tagName) (\(zipAsset.name))...")
        try await download(zipAsset.browserDownloadURL, archiveURL)

        if let shaName = plugin.sha256AssetName,
           let shaAsset = release.assets.first(where: { $0.name == shaName }) {
            let shaURL = tempRoot.appendingPathComponent("\(plugin.id)-\(shaName)")
            try await download(shaAsset.browserDownloadURL, shaURL)
            let shaText = try String(contentsOf: shaURL, encoding: .utf8)
            guard let expectedHash = HedgehogIntegration.parseSHA256Sums(shaText, matching: zipAsset.name) else {
                throw BottleUtilityError.message("SHA-256 entry for \(zipAsset.name) not found in \(shaName).")
            }
            let actualHash = try HedgehogIntegration.sha256Hex(of: archiveURL)
            guard actualHash == expectedHash else {
                throw BottleUtilityError.message("SHA-256 mismatch for \(zipAsset.name) (expected \(expectedHash.prefix(12))…, got \(actualHash.prefix(12))…).")
            }
            await log("Verified SHA-256 checksum for \(zipAsset.name).")
        }

        try BottleUtilityViewModel.runTool("/usr/bin/ditto", arguments: ["-x", "-k", archiveURL.path, extractDir.path])

        guard let foundDylib = findFile(named: plugin.dylibName, in: extractDir, maxDepth: 4) else {
            throw BottleUtilityError.message("Could not locate \(plugin.dylibName) inside \(zipAsset.name).")
        }

        let destURL = dylibURL(for: plugin)
        try fm.createDirectory(at: installRoot, withIntermediateDirectories: true)
        if fm.fileExists(atPath: destURL.path) {
            try fm.removeItem(at: destURL)
        }
        try fm.copyItem(at: foundDylib, to: destURL)
        _ = try? BottleUtilityViewModel.runTool("/usr/bin/xattr", arguments: ["-c", destURL.path])
        try? release.tagName.write(to: versionMarkerURL(for: plugin), atomically: true, encoding: .utf8)
    }

    static func remove(_ plugin: PluginSpec, bottlesPath: String) throws {
        let fm = FileManager.default
        let dylibPath = dylibURL(for: plugin).path
        if fm.fileExists(atPath: dylibPath) {
            try fm.removeItem(atPath: dylibPath)
        }
        let markerPath = versionMarkerURL(for: plugin).path
        if fm.fileExists(atPath: markerPath) {
            try? fm.removeItem(atPath: markerPath)
        }
        for confURL in BottleUtilityViewModel.bottleConfURLs(in: bottlesPath) {
            let existing = (try? String(contentsOf: confURL, encoding: .utf8)) ?? ""
            let hadDylib = existing.contains(dylibPath)
            try updateBottleDyldInsertLibraries(at: confURL, adding: [], removing: [dylibPath])
            if plugin.id == ue5Apple7.id && hadDylib {
                try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: "D3DM_SUPPORT_DXR", value: nil)
                try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: "D3DM_ENABLE_METALFX", value: nil)
            }
        }
    }

    // MARK: - DYLD_INSERT_LIBRARIES Composition

    private static let dyldRegex = try? NSRegularExpression(
        pattern: #"(?m)^\s*"DYLD_INSERT_LIBRARIES"\s*=\s*"([^"]*)""#
    )

    static func bottleHasDyldLibrary(confContent: String, dylibPath: String) -> Bool {
        let entries = parseDyldEntries(from: confContent)
        return entries.contains(dylibPath)
    }

    static func updateBottleDyldInsertLibraries(at confURL: URL, adding: [String], removing: [String]) throws {
        let content = try String(contentsOf: confURL, encoding: .utf8)
        var entries = parseDyldEntries(from: content)
        let removeSet = Set(removing)
        entries.removeAll { removeSet.contains($0) }
        for path in adding where !path.isEmpty && !entries.contains(path) {
            entries.append(path)
        }
        let newValue = entries.isEmpty ? nil : entries.joined(separator: ":")
        try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: "DYLD_INSERT_LIBRARIES", value: newValue)
    }

    private static func parseDyldEntries(from content: String) -> [String] {
        guard let regex = dyldRegex else { return [] }
        let range = NSRange(content.startIndex..<content.endIndex, in: content)
        guard let match = regex.firstMatch(in: content, range: range),
              let valueRange = Range(match.range(at: 1), in: content) else {
            return []
        }
        return content[valueRange]
            .split(separator: ":")
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private static func findFile(named name: String, in root: URL, maxDepth: Int) -> URL? {
        let fm = FileManager.default
        guard maxDepth >= 0,
              let items = try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey]) else {
            return nil
        }
        for item in items {
            if item.lastPathComponent == name {
                return item
            }
            if let isDir = try? item.resourceValues(forKeys: [.isDirectoryKey]).isDirectory, isDir,
               let found = findFile(named: name, in: item, maxDepth: maxDepth - 1) {
                return found
            }
        }
        return nil
    }
}
