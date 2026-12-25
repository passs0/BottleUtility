import Cocoa
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Component Status Model

struct ComponentStatus {
    var crossoverExists: Bool = false
    var versionString: String = "Not found"
    var hasGStreamer: Bool = false
    var hasGStreamerBackup: Bool = false
    var gstreamerInstalledTag: String = ""
    var latestGStreamerTag: String? = nil
    var gstreamerVersion: String = "Stock (Limited)"
    var hasRpath: Bool = false
    var hasD3DMetal: Bool = false
    var d3dMetalVersion: String = "Missing"
    var hasD3DMetalBackup: Bool = false
    var d3dMetalBackupVersion: String = ""
    var hasDXMT: Bool = false
    var hasDXMTBackup: Bool = false
    var dxmtInstalledTag: String = ""
    var latestDXMTTag: String? = nil
    var dxmtVersion: String = "Missing"
    var hasDXVK: Bool = false
    var hasDXVKBackup: Bool = false
    var dxvkInstalledTag: String = ""
    var latestDXVKTag: String? = nil
    var dxvkVersion: String = "Missing"
    var hasFSR4: Bool = false
    var fsr4InstalledTag: String = ""
    var latestFSR4Tag: String? = nil
    var fsr4Version: String = "Not Installed"
    var fsr4PanelEnabled: Bool = false
    var hasANRRuntime: Bool = false
    var fsr4Profile: FSR4Integration.FSR4ModelOption = .auto
    var fsr4ANREnabled: Bool = false
    var bottleCount: Int = 0

    var metalHudEnabled: Bool = false
    var gameModeEnabled: Bool = false
    var nvidiaSpoofEnabled: Bool = false
    var avxAndMsyncEnabled: Bool = false
    var fullscreenCursorLockEnabled: Bool = false
    var clamshellFixEnabled: Bool = false
    var decoupledMoltenVKEnabled: Bool = false
    var dxmtAsyncPresentEnabled: Bool = false
    var hasPatchedMoltenVK: Bool = false
    var moltenVKInstalledTag: String = ""
    var latestMoltenVKTag: String? = nil
    var moltenVKVersion: String = "Not Installed"
    var hasAudioFollow: Bool = false
    var audioFollowInstalledTag: String = ""
    var latestAudioFollowTag: String? = nil
    var audioFollowVersion: String = "Not Installed"
    var audioFollowEnabled: Bool = false
    var hasUE5Apple7: Bool = false
    var ue5Apple7InstalledTag: String = ""
    var latestUE5Apple7Tag: String? = nil
    var ue5Apple7Version: String = "Not Installed"
    var ue5Apple7Enabled: Bool = false
    var cacheSizeBytes: Int64 = 0

    var formattedCacheSize: String {
        ByteCountFormatter.string(fromByteCount: cacheSizeBytes, countStyle: .file)
    }

    static func normalizeTag(_ tag: String) -> String {
        let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("v") {
            return String(trimmed.dropFirst())
        }
        return trimmed
    }

    var gstreamerNeedsUpdate: Bool {
        guard hasGStreamer, let latest = latestGStreamerTag else { return false }
        let installedNorm = Self.normalizeTag(gstreamerInstalledTag)
        let latestNorm = Self.normalizeTag(latest)
        guard !installedNorm.isEmpty, !latestNorm.isEmpty else { return false }
        if installedNorm == latestNorm || installedNorm.hasPrefix(latestNorm + ".") {
            return false
        }
        return installedNorm.compare(latestNorm, options: .numeric) == .orderedAscending
    }

    var dxmtNeedsUpdate: Bool {
        guard hasDXMT else { return false }
        if dxmtInstalledTag.isEmpty {
            return true
        }
        guard let latest = latestDXMTTag else { return false }
        let installedNorm = Self.normalizeTag(dxmtInstalledTag)
        let latestNorm = Self.normalizeTag(latest)
        guard !installedNorm.isEmpty, !latestNorm.isEmpty else { return false }
        return installedNorm.compare(latestNorm, options: .numeric) == .orderedAscending
    }

    var isGStreamerUpToDate: Bool {
        hasGStreamer && !gstreamerNeedsUpdate
    }

    var isDXMTUpToDate: Bool {
        hasDXMT && !dxmtNeedsUpdate
    }

    var dxvkNeedsUpdate: Bool {
        guard hasDXVK else { return false }
        if dxvkInstalledTag.isEmpty {
            return true
        }
        guard let latest = latestDXVKTag else { return false }
        return Self.normalizeTag(dxvkInstalledTag) != Self.normalizeTag(latest)
    }

    var isDXVKUpToDate: Bool {
        hasDXVK && !dxvkNeedsUpdate
    }

    var fsr4NeedsUpdate: Bool {
        guard hasFSR4, let latest = latestFSR4Tag else { return false }
        let installedNorm = Self.normalizeTag(fsr4InstalledTag)
        let latestNorm = Self.normalizeTag(FSR4Integration.normalizeReleaseTag(latest))
        guard !installedNorm.isEmpty, !latestNorm.isEmpty else { return false }
        return installedNorm.compare(latestNorm, options: .numeric) == .orderedAscending
    }

    var isFSR4UpToDate: Bool {
        hasFSR4 && !fsr4NeedsUpdate
    }

    var moltenVKNeedsUpdate: Bool {
        guard hasPatchedMoltenVK, let latest = latestMoltenVKTag else { return false }
        let installedNorm = Self.normalizeTag(moltenVKInstalledTag)
        let latestNorm = Self.normalizeTag(latest)
        guard !installedNorm.isEmpty, !latestNorm.isEmpty else { return false }
        return installedNorm.compare(latestNorm, options: .numeric) == .orderedAscending
    }

    var isMoltenVKUpToDate: Bool {
        hasPatchedMoltenVK && !moltenVKNeedsUpdate
    }

    var audioFollowNeedsUpdate: Bool {
        guard hasAudioFollow, let latest = latestAudioFollowTag else { return false }
        let installedNorm = Self.normalizeTag(audioFollowInstalledTag)
        let latestNorm = Self.normalizeTag(latest)
        guard !installedNorm.isEmpty, !latestNorm.isEmpty else { return false }
        return installedNorm.compare(latestNorm, options: .numeric) == .orderedAscending
    }

    var isAudioFollowUpToDate: Bool {
        hasAudioFollow && !audioFollowNeedsUpdate
    }

    var ue5Apple7NeedsUpdate: Bool {
        guard hasUE5Apple7, let latest = latestUE5Apple7Tag else { return false }
        let installedNorm = Self.normalizeTag(ue5Apple7InstalledTag)
        let latestNorm = Self.normalizeTag(latest)
        guard !installedNorm.isEmpty, !latestNorm.isEmpty else { return false }
        return installedNorm.compare(latestNorm, options: .numeric) == .orderedAscending
    }

    var isUE5Apple7UpToDate: Bool {
        hasUE5Apple7 && !ue5Apple7NeedsUpdate
    }

    var hasUpdatesAvailable: Bool {
        gstreamerNeedsUpdate || dxmtNeedsUpdate || dxvkNeedsUpdate || fsr4NeedsUpdate || moltenVKNeedsUpdate || audioFollowNeedsUpdate || ue5Apple7NeedsUpdate
    }

    var hasAnyUndoablePatch: Bool {
        hasFSR4 || hasANRRuntime || hasDXMTBackup || hasDXVKBackup || hasGStreamerBackup || hasD3DMetalBackup || hasPatchedMoltenVK || hasAudioFollow || hasUE5Apple7
    }

    var isReady: Bool {
        crossoverExists && isGStreamerUpToDate && hasRpath && hasD3DMetal && isDXMTUpToDate && isDXVKUpToDate
    }

    var runtimeStatusText: String {
        if !crossoverExists || !hasGStreamer || !hasRpath || !hasD3DMetal || !hasDXMT || !hasDXVK {
            return "Patch Available"
        }
        return hasUpdatesAvailable ? "Update Available" : "Up to Date"
    }
}

// MARK: - Navigation Tabs

enum ActiveTab: String, CaseIterable, Identifiable {
    case patcher = "Runtime"
    case optimizations = "Tweaks"
    case maintenance = "Storage & Console"

    var id: String { rawValue }
    var iconName: String {
        switch self {
        case .patcher: return "bandage"
        case .optimizations: return "slider.horizontal.3"
        case .maintenance: return "internaldrive"
        }
    }
}

struct CrossOverInstallation: Identifiable, Hashable, Sendable {
    let path: String

    var id: String { path }
    var displayName: String {
        URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
    }
}

struct GitHubAsset: Decodable {
    let name: String
    let browserDownloadURL: URL

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
    }
}

struct GitHubRelease: Decodable {
    let tagName: String
    let assets: [GitHubAsset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case assets
    }
}

enum BottleUtilityError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let text): return text
        }
    }
}

// MARK: - View Model

@MainActor
final class BottleUtilityViewModel: ObservableObject {
    @Published var status = ComponentStatus()
    @Published var isBusy = false
    @Published var activeTab: ActiveTab = .patcher
    @Published private(set) var installedCrossOvers: [CrossOverInstallation] = []
    @Published var selectedCrossOverPath = "/Applications/CrossOver.app"

    private var cachedLatestGStreamerTag: String?
    private var cachedLatestDXMTTag: String?
    private var cachedLatestDXVKTag: String?
    private var cachedLatestFSR4Tag: String?
    private var cachedLatestMoltenVKTag: String?
    private var cachedLatestAudioFollowTag: String?
    private var cachedLatestUE5Apple7Tag: String?
    private var lastReleaseCheckDate: Date?

    // Patcher options
    @Published var updateGStreamer = true
    @Published var updateDXMT = true
    @Published var updateDXVK = true
    @Published var updateFSR4 = FSR4Integration.isSupportedMacOS
    @Published var updateANR = FSR4Integration.isSupportedMacOS
    @Published var updateMoltenVK = true
    @Published var updateAudioFollow = true
    @Published var updateUE5Apple7 = BottlePluginIntegration.isApple7GPU
    @Published var enableAVXAndMSync = true

    // Optimization options
    @Published var toggleMetalHUD = false
    @Published var toggleNvidiaSpoof = true
    @Published var toggleGameMode = true
    @Published var toggleFullscreenCursorLock = false
    @Published var toggleClamshellFix = false
    @Published var toggleDecoupledMoltenVK = false
    @Published var toggleDXMTAsyncPresent = true
    @Published var toggleAudioFollow = false
    @Published var toggleUE5Apple7 = false
    @Published var toggleFSR4Panel = false
    @Published var fsr4Profile: FSR4Integration.FSR4ModelOption = .auto
    @Published var toggleFSR4ANR = false

    @Published var logs: [String] = []

    var cxAppPath: String { selectedCrossOverPath }
    var selectedCrossOverName: String {
        CrossOverInstallation(path: selectedCrossOverPath).displayName
    }
    var bottlesPath: String { Self.bottlePath(for: selectedCrossOverPath) }

    init() {
        installedCrossOvers = Self.discoverCrossOvers()
        if let stable = installedCrossOvers.first(where: { $0.displayName == "CrossOver" }) {
            selectedCrossOverPath = stable.path
        } else if let first = installedCrossOvers.first {
            selectedCrossOverPath = first.path
        }

        if CommandLine.arguments.contains("--tab-optimizations") {
            activeTab = .optimizations
        } else if CommandLine.arguments.contains("--tab-maintenance") {
            activeTab = .maintenance
        }
    }

    func appendLog(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        logs.append("[\(timestamp)] \(message)")
    }

    func clearLogs() {
        logs.removeAll()
    }

    func copyLogs() {
        let text = logs.joined(separator: "\n")
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    func refreshStatus() {
        let found = Self.discoverCrossOvers()
        installedCrossOvers = found
        if !found.contains(where: { $0.path == selectedCrossOverPath }) {
            selectedCrossOverPath = found.first(where: { $0.displayName == "CrossOver" })?.path
                ?? found.first?.path
                ?? "/Applications/CrossOver.app"
        }

        let cxPath = cxAppPath
        let btlPath = bottlesPath
        let cachedGst = cachedLatestGStreamerTag
        let cachedDxmt = cachedLatestDXMTTag
        let cachedDxvk = cachedLatestDXVKTag
        let cachedFsr4 = cachedLatestFSR4Tag
        let cachedMvk = cachedLatestMoltenVKTag
        let cachedAudioFollow = cachedLatestAudioFollowTag
        let cachedUE5Apple7 = cachedLatestUE5Apple7Tag
        let shouldFetchReleases = lastReleaseCheckDate.map { Date().timeIntervalSince($0) > 300 } ?? true

        Task.detached {
            // 1. Immediately populate local status so the UI never flashes "Not found" while waiting on GitHub
            let immediate = Self.inspectStatus(
                cxAppPath: cxPath,
                bottlesPath: btlPath,
                latestGStreamerTag: cachedGst,
                latestDXMTTag: cachedDxmt,
                latestDXVKTag: cachedDxvk,
                latestFSR4Tag: cachedFsr4,
                latestMoltenVKTag: cachedMvk,
                latestAudioFollowTag: cachedAudioFollow,
                latestUE5Apple7Tag: cachedUE5Apple7
            )
            await MainActor.run {
                guard self.selectedCrossOverPath == cxPath else { return }
                self.status = immediate
                self.toggleMetalHUD = immediate.metalHudEnabled
                self.toggleNvidiaSpoof = immediate.nvidiaSpoofEnabled
                self.toggleGameMode = immediate.gameModeEnabled
                self.enableAVXAndMSync = immediate.avxAndMsyncEnabled
                self.toggleFullscreenCursorLock = immediate.fullscreenCursorLockEnabled
                self.toggleClamshellFix = immediate.clamshellFixEnabled
                self.toggleDecoupledMoltenVK = immediate.decoupledMoltenVKEnabled
                self.toggleDXMTAsyncPresent = immediate.dxmtAsyncPresentEnabled
                self.toggleAudioFollow = immediate.audioFollowEnabled
                self.toggleUE5Apple7 = immediate.ue5Apple7Enabled
                self.toggleFSR4Panel = immediate.fsr4PanelEnabled
                self.fsr4Profile = immediate.fsr4Profile
                self.toggleFSR4ANR = immediate.fsr4ANREnabled
            }

            // 2. Fetch latest GitHub releases in the background and refresh update badges
            var latestGst = cachedGst
            var latestDxmt = cachedDxmt
            var latestDxvk = cachedDxvk
            var latestFsr4 = cachedFsr4
            var latestMvk = cachedMvk
            var latestAudioFollow = cachedAudioFollow
            var latestUE5Apple7 = cachedUE5Apple7
            if shouldFetchReleases || latestGst == nil || latestDxmt == nil || latestDxvk == nil || latestFsr4 == nil || latestMvk == nil || latestAudioFollow == nil || latestUE5Apple7 == nil {
                async let gstRel = try? self.fetchLatestGitHubRelease(repo: "Sikarugir-App/gstreamer")
                async let dxmtRel = try? self.fetchLatestGitHubRelease(repo: "3Shain/dxmt")
                async let dxvkRel = try? self.fetchLatestGitHubRelease(repo: "Gcenx/DXVK-macOS")
                async let fsr4Rel = try? self.fetchLatestFSR4MacRelease()
                async let mvkRel = try? self.fetchLatestGitHubRelease(repo: HedgehogIntegration.repo)
                async let audioRel = try? self.fetchLatestGitHubRelease(repo: BottlePluginIntegration.audioFollow.repo)
                async let apple7Rel = try? self.fetchLatestGitHubRelease(repo: BottlePluginIntegration.ue5Apple7.repo)
                if let tag = await gstRel?.tagName { latestGst = tag }
                if let tag = await dxmtRel?.tagName { latestDxmt = tag }
                if let tag = await dxvkRel?.tagName { latestDxvk = tag }
                if let tag = await fsr4Rel?.tagName { latestFsr4 = tag }
                if let tag = await mvkRel?.tagName { latestMvk = tag }
                if let tag = await audioRel?.tagName { latestAudioFollow = tag }
                if let tag = await apple7Rel?.tagName { latestUE5Apple7 = tag }
            }
            let finalLatestGst = latestGst
            let finalLatestDxmt = latestDxmt
            let finalLatestDxvk = latestDxvk
            let finalLatestFsr4 = latestFsr4
            let finalLatestMvk = latestMvk
            let finalLatestAudioFollow = latestAudioFollow
            let finalLatestUE5Apple7 = latestUE5Apple7
            let next = Self.inspectStatus(
                cxAppPath: cxPath,
                bottlesPath: btlPath,
                latestGStreamerTag: finalLatestGst,
                latestDXMTTag: finalLatestDxmt,
                latestDXVKTag: finalLatestDxvk,
                latestFSR4Tag: finalLatestFsr4,
                latestMoltenVKTag: finalLatestMvk,
                latestAudioFollowTag: finalLatestAudioFollow,
                latestUE5Apple7Tag: finalLatestUE5Apple7
            )
            await MainActor.run {
                guard self.selectedCrossOverPath == cxPath else { return }
                if finalLatestGst != nil { self.cachedLatestGStreamerTag = finalLatestGst }
                if finalLatestDxmt != nil { self.cachedLatestDXMTTag = finalLatestDxmt }
                if finalLatestDxvk != nil { self.cachedLatestDXVKTag = finalLatestDxvk }
                if finalLatestFsr4 != nil { self.cachedLatestFSR4Tag = finalLatestFsr4 }
                if finalLatestMvk != nil { self.cachedLatestMoltenVKTag = finalLatestMvk }
                if finalLatestAudioFollow != nil { self.cachedLatestAudioFollowTag = finalLatestAudioFollow }
                if finalLatestUE5Apple7 != nil { self.cachedLatestUE5Apple7Tag = finalLatestUE5Apple7 }
                if shouldFetchReleases { self.lastReleaseCheckDate = Date() }
                self.status = next
                self.toggleMetalHUD = next.metalHudEnabled
                self.toggleNvidiaSpoof = next.nvidiaSpoofEnabled
                self.toggleGameMode = next.gameModeEnabled
                self.enableAVXAndMSync = next.avxAndMsyncEnabled
                self.toggleFullscreenCursorLock = next.fullscreenCursorLockEnabled
                self.toggleClamshellFix = next.clamshellFixEnabled
                self.toggleDecoupledMoltenVK = next.decoupledMoltenVKEnabled
                self.toggleDXMTAsyncPresent = next.dxmtAsyncPresentEnabled
                self.toggleAudioFollow = next.audioFollowEnabled
                self.toggleUE5Apple7 = next.ue5Apple7Enabled
                self.toggleFSR4Panel = next.fsr4PanelEnabled
                self.fsr4Profile = next.fsr4Profile
                self.toggleFSR4ANR = next.fsr4ANREnabled
            }
        }
    }

    nonisolated static func discoverCrossOvers() -> [CrossOverInstallation] {
        let fm = FileManager.default
        let roots = [
            "/Applications",
            URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications").path
        ]
        let names = ["CrossOver.app", "CrossOver Preview.app"]
        var found: [CrossOverInstallation] = []
        for root in roots {
            for name in names {
                let path = URL(fileURLWithPath: root).appendingPathComponent(name).path
                guard fm.fileExists(atPath: path) else { continue }
                if !found.contains(where: { $0.path == path }) {
                    found.append(CrossOverInstallation(path: path))
                }
            }
        }
        return found.sorted { lhs, rhs in
            let leftIsPreview = lhs.displayName.localizedCaseInsensitiveContains("Preview")
            let rightIsPreview = rhs.displayName.localizedCaseInsensitiveContains("Preview")
            return leftIsPreview == rightIsPreview ? lhs.path < rhs.path : !leftIsPreview
        }
    }

    nonisolated static func runtimeLibSubdir(for cxAppPath: String) -> String {
        let x86_64Path = "\(cxAppPath)/Contents/SharedSupport/CrossOver/lib/x86_64"
        return FileManager.default.fileExists(atPath: x86_64Path) ? "lib/x86_64" : "lib64"
    }

    nonisolated static func appleGptkSubdir(for cxAppPath: String) -> String {
        let libGptk = "\(cxAppPath)/Contents/SharedSupport/CrossOver/lib/apple_gptk/external/D3DMetal.framework/D3DMetal"
        return FileManager.default.fileExists(atPath: libGptk) ? "lib/apple_gptk" : "lib64/apple_gptk"
    }

    nonisolated static func gptkBackupDir(for cxAppPath: String) -> String {
        componentBackupDir(for: cxAppPath, component: "apple_gptk")
    }

    nonisolated static func componentBackupDir(for cxAppPath: String, component: String) -> String {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let name = CrossOverInstallation(path: cxAppPath).displayName
        return appSupport
            .appendingPathComponent("BottleUtility/Backups/\(name)/\(component)", isDirectory: true)
            .path
    }

    nonisolated static func backupDirectoryIfNeeded(from source: URL, to backup: URL) throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath: source.path), !fm.fileExists(atPath: backup.path) else { return }
        try fm.createDirectory(at: backup.deletingLastPathComponent(), withIntermediateDirectories: true)
        try runTool("/usr/bin/ditto", arguments: [source.path, backup.path])
    }

    private nonisolated static let bottlePathRegex = try? NSRegularExpression(
        pattern: #"(?m)^\s*"CX_BOTTLE_PATH"\s*=\s*"([^"]+)""#
    )

    nonisolated static func bottlePath(for cxAppPath: String) -> String {
        let fallback = ("~/Library/Application Support/CrossOver/Bottles" as NSString).expandingTildeInPath
        let configPath = "\(cxAppPath)/Contents/SharedSupport/CrossOver/etc/CrossOver.conf"
        guard let config = try? String(contentsOfFile: configPath, encoding: .utf8),
              let regex = bottlePathRegex,
              let match = regex.firstMatch(in: config, range: NSRange(config.startIndex..., in: config)),
              let range = Range(match.range(at: 1), in: config) else {
            return fallback
        }

        let configuredPath = String(config[range])
            .replacingOccurrences(of: "${USER}", with: NSUserName())
            .replacingOccurrences(of: "$USER", with: NSUserName())
            .replacingOccurrences(of: "${HOME}", with: NSHomeDirectory())
            .replacingOccurrences(of: "$HOME", with: NSHomeDirectory())
        let firstPath = configuredPath.split(separator: ":", omittingEmptySubsequences: true).first.map(String.init)
        guard let firstPath else { return fallback }
        return (firstPath as NSString).expandingTildeInPath
    }

    nonisolated static func inspectStatus(
        cxAppPath: String,
        bottlesPath: String,
        latestGStreamerTag: String? = nil,
        latestDXMTTag: String? = nil,
        latestDXVKTag: String? = nil,
        latestFSR4Tag: String? = nil,
        latestMoltenVKTag: String? = nil,
        latestAudioFollowTag: String? = nil,
        latestUE5Apple7Tag: String? = nil
    ) -> ComponentStatus {
        let fm = FileManager.default
        var next = ComponentStatus()
        next.latestGStreamerTag = latestGStreamerTag
        next.latestDXMTTag = latestDXMTTag
        next.latestDXVKTag = latestDXVKTag
        next.latestFSR4Tag = latestFSR4Tag
        next.latestMoltenVKTag = latestMoltenVKTag
        next.latestAudioFollowTag = latestAudioFollowTag
        next.latestUE5Apple7Tag = latestUE5Apple7Tag
        next.crossoverExists = fm.fileExists(atPath: cxAppPath)
        next.hasPatchedMoltenVK = HedgehogIntegration.hasInstalledMoltenVK
        if next.hasPatchedMoltenVK {
            next.moltenVKInstalledTag = HedgehogIntegration.installedMoltenVKTag()
            if next.moltenVKInstalledTag.isEmpty {
                if let latest = latestMoltenVKTag {
                    next.moltenVKVersion = "Installed (v\(ComponentStatus.normalizeTag(latest)) available)"
                } else {
                    next.moltenVKVersion = "Installed"
                }
            } else {
                let displayTag = "v\(ComponentStatus.normalizeTag(next.moltenVKInstalledTag))"
                if next.moltenVKNeedsUpdate, let latest = latestMoltenVKTag {
                    next.moltenVKVersion = "\(displayTag) (v\(ComponentStatus.normalizeTag(latest)) available)"
                } else {
                    next.moltenVKVersion = displayTag
                }
            }
        } else if let latest = latestMoltenVKTag {
            next.moltenVKVersion = "Not Installed (v\(ComponentStatus.normalizeTag(latest)) available)"
        } else {
            next.moltenVKVersion = "Not Installed"
        }

        let audioSpec = BottlePluginIntegration.audioFollow
        next.hasAudioFollow = BottlePluginIntegration.isInstalled(audioSpec)
        if next.hasAudioFollow {
            next.audioFollowInstalledTag = BottlePluginIntegration.installedTag(for: audioSpec)
        }
        next.audioFollowVersion = BottlePluginIntegration.versionDisplay(
            for: audioSpec,
            installed: next.hasAudioFollow,
            installedTag: next.audioFollowInstalledTag,
            latestTag: latestAudioFollowTag,
            needsUpdate: next.audioFollowNeedsUpdate
        )

        let apple7Spec = BottlePluginIntegration.ue5Apple7
        next.hasUE5Apple7 = BottlePluginIntegration.isInstalled(apple7Spec)
        if next.hasUE5Apple7 {
            next.ue5Apple7InstalledTag = BottlePluginIntegration.installedTag(for: apple7Spec)
        }
        next.ue5Apple7Version = BottlePluginIntegration.versionDisplay(
            for: apple7Spec,
            installed: next.hasUE5Apple7,
            installedTag: next.ue5Apple7InstalledTag,
            latestTag: latestUE5Apple7Tag,
            needsUpdate: next.ue5Apple7NeedsUpdate
        )

        let audioDylibPath = BottlePluginIntegration.dylibURL(for: audioSpec).path
        let apple7DylibPath = BottlePluginIntegration.dylibURL(for: apple7Spec).path

        if let items = try? fm.contentsOfDirectory(atPath: bottlesPath) {
            let bottleDirs = items.filter { item in
                fm.fileExists(atPath: "\(bottlesPath)/\(item)/cxbottle.conf")
            }
            next.bottleCount = bottleDirs.count

            // Check if any bottle has Metal HUD, NVIDIA spoof, or MSync enabled
            for dir in bottleDirs {
                let confPath = "\(bottlesPath)/\(dir)/cxbottle.conf"
                if let content = try? String(contentsOfFile: confPath, encoding: .utf8) {
                    if content.contains("\"MTL_HUD_ENABLED\" = \"1\"") {
                        next.metalHudEnabled = true
                    }
                    if content.contains("\"D3DM_VENDOR_ID\" = \"0x10DE\"") {
                        next.nvidiaSpoofEnabled = true
                    }
                    if content.contains("\"WINEMSYNC\" = \"1\"") && content.contains("\"ROSETTA_ADVERTISE_AVX\" = \"1\"") {
                        next.avxAndMsyncEnabled = true
                    }
                    if content.contains("\"MVK_CONFIG_DECOUPLED_PRESENTATION\" = \"1\"") {
                        next.decoupledMoltenVKEnabled = true
                    }
                    if content.contains("\"DXMT_ASYNC_PRESENT\" = \"1\"") {
                        next.dxmtAsyncPresentEnabled = true
                    }
                    if BottlePluginIntegration.bottleHasDyldLibrary(confContent: content, dylibPath: audioDylibPath) {
                        next.audioFollowEnabled = true
                    }
                    if BottlePluginIntegration.bottleHasDyldLibrary(confContent: content, dylibPath: apple7DylibPath) {
                        next.ue5Apple7Enabled = true
                    }
                    let clamshellDylibPath = BottlePluginIntegration.clamshellFixDestURL.path
                    if BottlePluginIntegration.bottleHasDyldLibrary(confContent: content, dylibPath: clamshellDylibPath) {
                        next.clamshellFixEnabled = true
                    }
                }
                let userRegPath = "\(bottlesPath)/\(dir)/user.reg"
                if let regContent = try? String(contentsOfFile: userRegPath, encoding: .utf8),
                   regContent.range(of: #""CaptureDisplaysForFullscreen"\s*=\s*"[Yy]""#, options: .regularExpression) != nil {
                    next.fullscreenCursorLockEnabled = true
                }
            }
        }

        if next.crossoverExists {
            let cxInfPath = "\(cxAppPath)/Contents/SharedSupport/CrossOver/share/crossover/bottle_data/crossover.inf"
            if let infContent = try? String(contentsOfFile: cxInfPath, encoding: .utf8),
               infContent.contains(#"HKCU,"Software\Wine\Mac Driver","CaptureDisplaysForFullscreen",2,"Y""#) {
                next.fullscreenCursorLockEnabled = true
            }
            let plistPath = "\(cxAppPath)/Contents/Info.plist"
            if let dict = NSDictionary(contentsOfFile: plistPath) {
                let shortVer = dict["CFBundleShortVersionString"] as? String ?? "?"
                let buildVer = dict["CFBundleVersion"] as? String ?? "?"
                next.versionString = "\(shortVer) (\(buildVer))"
                if let cat = dict["LSApplicationCategoryType"] as? String, cat == "public.app-category.games" {
                    next.gameModeEnabled = true
                }
            }

            let runtimeSubdir = runtimeLibSubdir(for: cxAppPath)
            let runtimeBase = "\(cxAppPath)/Contents/SharedSupport/CrossOver/\(runtimeSubdir)"
            let libavPath = "\(runtimeBase)/gstreamer-1.0/libgstlibav.dylib"
            next.hasGStreamer = fm.fileExists(atPath: libavPath)
            next.hasGStreamerBackup = fm.fileExists(atPath: componentBackupDir(for: cxAppPath, component: "gstreamer"))
            if next.hasGStreamer {
                let gstMarker = "\(runtimeBase)/GStreamer.framework/.bottleutility_version"
                let gstPlist = "\(runtimeBase)/GStreamer.framework/Versions/Current/Resources/Info.plist"
                if let markerTag = try? String(contentsOfFile: gstMarker, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
                   !markerTag.isEmpty {
                    next.gstreamerInstalledTag = markerTag
                } else if let gstDict = NSDictionary(contentsOfFile: gstPlist),
                          let gstVer = gstDict["CFBundleShortVersionString"] as? String {
                    next.gstreamerInstalledTag = gstVer
                }

                let displayTag = next.gstreamerInstalledTag.isEmpty ? "Full" : "v\(ComponentStatus.normalizeTag(next.gstreamerInstalledTag))"
                if next.gstreamerNeedsUpdate, let latest = latestGStreamerTag {
                    next.gstreamerVersion = "\(displayTag) (v\(ComponentStatus.normalizeTag(latest)) available)"
                } else if !next.gstreamerInstalledTag.isEmpty {
                    next.gstreamerVersion = "\(displayTag) (Full + FFmpeg)"
                } else {
                    next.gstreamerVersion = "Full (GStreamer.framework)"
                }
            }

            let gptkBase = "\(cxAppPath)/Contents/SharedSupport/CrossOver/\(appleGptkSubdir(for: cxAppPath))"
            let d3dMetalFramework = "\(gptkBase)/external/D3DMetal.framework"
            let d3dMetalBin = "\(d3dMetalFramework)/D3DMetal"
            next.hasD3DMetal = fm.fileExists(atPath: d3dMetalBin)
            var currentD3DMetalVer: String? = nil
            if next.hasD3DMetal {
                if let ver = readD3DMetalVersion(at: d3dMetalFramework) {
                    currentD3DMetalVer = ver
                    next.d3dMetalVersion = "v\(ver)"
                } else {
                    next.d3dMetalVersion = "Installed (Protected)"
                }
            }

            let gptkCustomMarker = "\(gptkBase)/.bottleutility_gptk_installed"
            let isCustomGPTK = fm.fileExists(atPath: gptkCustomMarker)
            let backupBase = gptkBackupDir(for: cxAppPath)
            let backupFramework = "\(backupBase)/external/D3DMetal.framework"
            let backupBin = "\(backupFramework)/D3DMetal"
            if fm.fileExists(atPath: backupBin) {
                let backupVer = readD3DMetalVersion(at: backupFramework)
                let backupIsStale = !isCustomGPTK && backupVer != nil && currentD3DMetalVer != nil && backupVer != currentD3DMetalVer
                if !backupIsStale {
                    next.hasD3DMetalBackup = true
                    next.d3dMetalBackupVersion = backupVer.map { "v\($0)" } ?? "Stock"
                }
            }

            let dxmtBase = "\(cxAppPath)/Contents/SharedSupport/CrossOver/lib/dxmt"
            let dxmtPath = "\(dxmtBase)/x86_64-windows/d3d11.dll"
            next.hasDXMT = fm.fileExists(atPath: dxmtPath)
            next.hasDXMTBackup = fm.fileExists(atPath: componentBackupDir(for: cxAppPath, component: "dxmt"))
            if next.hasDXMT {
                let dxmtMarker = "\(dxmtBase)/.bottleutility_version"
                if let markerTag = try? String(contentsOfFile: dxmtMarker, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
                   !markerTag.isEmpty {
                    next.dxmtInstalledTag = markerTag
                }
                if next.dxmtInstalledTag.isEmpty {
                    if let latest = latestDXMTTag {
                        next.dxmtVersion = "Stock (v\(ComponentStatus.normalizeTag(latest)) available)"
                    } else {
                        next.dxmtVersion = "Stock (Builtin)"
                    }
                } else {
                    let displayTag = "v\(ComponentStatus.normalizeTag(next.dxmtInstalledTag))"
                    if next.dxmtNeedsUpdate, let latest = latestDXMTTag {
                        next.dxmtVersion = "\(displayTag) (v\(ComponentStatus.normalizeTag(latest)) available)"
                    } else {
                        next.dxmtVersion = displayTag
                    }
                }
            } else {
                next.dxmtVersion = "Missing"
            }

            let dxvkBase = "\(cxAppPath)/Contents/SharedSupport/CrossOver/lib/dxvk"
            let dxvkPath = "\(dxvkBase)/x86_64-windows/d3d11.dll"
            next.hasDXVK = fm.fileExists(atPath: dxvkPath)
            next.hasDXVKBackup = fm.fileExists(atPath: componentBackupDir(for: cxAppPath, component: "dxvk"))
            if next.hasDXVK {
                let dxvkMarker = "\(dxvkBase)/.bottleutility_version"
                if let markerTag = try? String(contentsOfFile: dxvkMarker, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
                   !markerTag.isEmpty {
                    next.dxvkInstalledTag = markerTag
                }
                if next.dxvkInstalledTag.isEmpty {
                    if let latest = latestDXVKTag {
                        next.dxvkVersion = "Stock (v\(ComponentStatus.normalizeTag(latest)) available)"
                    } else {
                        next.dxvkVersion = "Stock (Builtin)"
                    }
                } else {
                    let displayTag = "v\(ComponentStatus.normalizeTag(next.dxvkInstalledTag))"
                    if next.dxvkNeedsUpdate, let latest = latestDXVKTag {
                        next.dxvkVersion = "\(displayTag) (v\(ComponentStatus.normalizeTag(latest)) available)"
                    } else {
                        next.dxvkVersion = displayTag
                    }
                }
            } else {
                next.dxvkVersion = "Missing"
            }

            let wineGstPaths = [
                "\(cxAppPath)/Contents/SharedSupport/CrossOver/lib/wine/x86_64-unix/winegstreamer.so",
                "\(cxAppPath)/Contents/SharedSupport/CrossOver/lib/wine/aarch64-unix/winegstreamer.so"
            ].filter { fm.fileExists(atPath: $0) }
            if !wineGstPaths.isEmpty, let needle = "GStreamer.framework/Versions/Current/lib".data(using: .utf8) {
                next.hasRpath = wineGstPaths.allSatisfy { path in
                    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return false }
                    return data.range(of: needle) != nil
                }
            }

            let gptkSubdir = appleGptkSubdir(for: cxAppPath)
            next.hasFSR4 = FSR4Integration.isInstalled(cxAppPath: cxAppPath, gptkSubdir: gptkSubdir)
            next.fsr4PanelEnabled = FSR4Integration.isPanelEnabled(in: bottlesPath)
            next.hasANRRuntime = FSR4Integration.hasANRRuntime
            next.fsr4Profile = FSR4Integration.currentProfile(in: bottlesPath)
            next.fsr4ANREnabled = FSR4Integration.isANREnabled(in: bottlesPath)
            if next.hasFSR4 {
                next.fsr4InstalledTag = FSR4Integration.installedVersionTag()
                if next.fsr4InstalledTag.isEmpty {
                    if let latest = latestFSR4Tag {
                        let latestNorm = ComponentStatus.normalizeTag(FSR4Integration.normalizeReleaseTag(latest))
                        next.fsr4Version = "Installed (v\(latestNorm) available)"
                    } else {
                        next.fsr4Version = "Installed"
                    }
                } else {
                    let displayTag = "v\(ComponentStatus.normalizeTag(next.fsr4InstalledTag))"
                    if next.fsr4NeedsUpdate, let latest = latestFSR4Tag {
                        let latestNorm = ComponentStatus.normalizeTag(FSR4Integration.normalizeReleaseTag(latest))
                        next.fsr4Version = "\(displayTag) (v\(latestNorm) available)"
                    } else {
                        next.fsr4Version = displayTag
                    }
                }
            } else if !FSR4Integration.isSupportedMacOS {
                next.fsr4Version = "Requires macOS 26+"
            } else if let latest = latestFSR4Tag {
                let latestNorm = ComponentStatus.normalizeTag(FSR4Integration.normalizeReleaseTag(latest))
                next.fsr4Version = "Not Installed (v\(latestNorm) available)"
            } else {
                next.fsr4Version = "Not Installed"
            }
        }

        // Calculate cache sizes
        var totalCache: Int64 = 0
        let cxSupportDir = ("~/Library/Application Support/CrossOver" as NSString).expandingTildeInPath
        if let entries = try? fm.contentsOfDirectory(atPath: cxSupportDir) {
            for entry in entries where entry.hasPrefix("gstreamer-1.0-registry.") && entry.hasSuffix(".bin") {
                let path = (cxSupportDir as NSString).appendingPathComponent(entry)
                if let attr = try? fm.attributesOfItem(atPath: path), let sz = attr[.size] as? Int64 {
                    totalCache += sz
                }
            }
        }

        // Check /var/folders for d3dm caches
        if let enumerator = fm.enumerator(at: URL(fileURLWithPath: "/var/folders"), includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles]) {
            for case let fileURL as URL in enumerator {
                if fileURL.lastPathComponent.lowercased().contains("d3dm") {
                    if let sz = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                        totalCache += Int64(sz)
                    }
                }
            }
        }
        next.cacheSizeBytes = totalCache

        return next
    }

    // MARK: - Actions

    private func performBackgroundTask(_ work: @escaping () async throws -> Void) {
        guard !isBusy else { return }
        isBusy = true
        logs.removeAll()

        Task.detached {
            do {
                try await work()
            } catch {
                await MainActor.run {
                    self.appendLog("[Error] \(error.localizedDescription)")
                }
            }
            await MainActor.run {
                self.isBusy = false
                self.refreshStatus()
            }
        }
    }

    nonisolated private func log(_ message: String) async {
        await MainActor.run {
            self.appendLog(message)
        }
    }

    func runPatch() {
        let current = status
        let doGst = updateGStreamer
        let doDxmt = updateDXMT
        let doDxvk = updateDXVK
        let doFsr4 = updateFSR4
        let doAnr = updateANR
        let doMvk = updateMoltenVK
        let doAudioFollow = updateAudioFollow
        let doUE5Apple7 = updateUE5Apple7
        let doFsr4Panel = toggleFSR4Panel
        let doFsr4Profile = fsr4Profile
        let doFsr4ANR = toggleFSR4ANR
        let doPerf = enableAVXAndMSync
        let cxPath = cxAppPath
        let cxName = selectedCrossOverName
        let btlPath = bottlesPath
        let runtimeSubdir = Self.runtimeLibSubdir(for: cxPath)
        let gptkSubdir = Self.appleGptkSubdir(for: cxPath)

        performBackgroundTask {
            await self.log("Starting Bottle Utility patch on \(cxName).app...")
            await self.terminateCrossOverProcesses(cxAppPath: cxPath)

            let fm = FileManager.default
            let sharedSupport = URL(fileURLWithPath: cxPath)
                .appendingPathComponent("Contents/SharedSupport/CrossOver", isDirectory: true)
            let tempRoot = fm.temporaryDirectory.appendingPathComponent("BottleUtility-\(UUID().uuidString)", isDirectory: true)
            try fm.createDirectory(at: tempRoot, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: tempRoot) }
            var didModifyBundle = false

            if doGst {
                if current.isGStreamerUpToDate && current.hasRpath {
                    await self.log("[Skip] GStreamer + FFmpeg is already up to date (\(current.gstreamerVersion)).")
                } else {
                    await self.log("Resolving latest GStreamer build from Sikarugir-App/gstreamer...")
                    let release = try? await self.fetchLatestGitHubRelease(repo: "Sikarugir-App/gstreamer")
                    let tag = release?.tagName ?? "1.28.9"
                    let runtimeDir = sharedSupport.appendingPathComponent(runtimeSubdir, isDirectory: true)
                    let x64GstURL = sharedSupport.appendingPathComponent("lib/wine/x86_64-unix/winegstreamer.so")
                    let arm64GstURL = sharedSupport.appendingPathComponent("lib/wine/aarch64-unix/winegstreamer.so")
                    let hasArm64Gst = fm.fileExists(atPath: arm64GstURL.path)
                    let preferredSuffix = hasArm64Gst ? "-universal.tar.xz" : "-x86_64.tar.xz"
                    let gstURL = release?.assets.first(where: { $0.name.hasSuffix(preferredSuffix) })?.browserDownloadURL
                        ?? release?.assets.first(where: { $0.name.hasSuffix("-x86_64.tar.xz") })?.browserDownloadURL
                        ?? URL(string: "https://github.com/Sikarugir-App/gstreamer/releases/download/\(tag)/gstreamer-1.0-\(tag)\(preferredSuffix)")!

                    let gstBackupDir = URL(fileURLWithPath: Self.componentBackupDir(for: cxPath, component: "gstreamer"), isDirectory: true)
                    if !fm.fileExists(atPath: gstBackupDir.path) {
                        try fm.createDirectory(at: gstBackupDir, withIntermediateDirectories: true)
                        if fm.fileExists(atPath: x64GstURL.path) {
                            try Self.runTool("/usr/bin/ditto", arguments: [x64GstURL.path, gstBackupDir.appendingPathComponent("winegstreamer.so").path])
                        }
                        if hasArm64Gst {
                            try Self.runTool("/usr/bin/ditto", arguments: [arm64GstURL.path, gstBackupDir.appendingPathComponent("winegstreamer-aarch64.so").path])
                        }
                        let existingFw = runtimeDir.appendingPathComponent("GStreamer.framework")
                        if fm.fileExists(atPath: existingFw.path) {
                            try Self.runTool("/usr/bin/ditto", arguments: [existingFw.path, gstBackupDir.appendingPathComponent("GStreamer.framework").path])
                        }
                    }

                    await self.log("Downloading & extracting GStreamer \(tag) (\(hasArm64Gst ? "universal" : "x86_64"), with FFmpeg/libav) into \(runtimeSubdir)...")
                    let archiveURL = tempRoot.appendingPathComponent("gstreamer.tar.xz")
                    try await self.downloadFile(from: gstURL, to: archiveURL)

                    try fm.createDirectory(at: runtimeDir, withIntermediateDirectories: true)
                    let frameworkURL = runtimeDir.appendingPathComponent("GStreamer.framework", isDirectory: true)
                    try? fm.removeItem(at: frameworkURL)

                    try Self.runTool("/usr/bin/tar", arguments: ["-xJf", archiveURL.path, "-C", runtimeDir.path])
                    try? tag.write(to: frameworkURL.appendingPathComponent(".bottleutility_version"), atomically: true, encoding: .utf8)

                    await self.log("Cleaning conflicting stock GStreamer/GLib libraries & linking plugins...")
                    let conflictPrefixes = [
                        "libgst", "libglib-2.0", "libgobject-2.0", "libgio-2.0",
                        "libgmodule-2.0", "libgthread-2.0", "libpcre2", "libintl", "libffi"
                    ]
                    if let entries = try? fm.contentsOfDirectory(at: runtimeDir, includingPropertiesForKeys: nil) {
                        for entry in entries where entry.pathExtension == "dylib" {
                            let name = entry.lastPathComponent
                            if conflictPrefixes.contains(where: { name.hasPrefix($0) }) {
                                try? fm.removeItem(at: entry)
                            }
                        }
                    }
                    let pluginsLink = runtimeDir.appendingPathComponent("gstreamer-1.0")
                    try? fm.removeItem(at: pluginsLink)
                    try fm.createSymbolicLink(atPath: pluginsLink.path, withDestinationPath: "GStreamer.framework/Versions/Current/lib/gstreamer-1.0")

                    await self.log("Linking winegstreamer.so to GStreamer.framework...")
                    for (archLabel, soURL) in [("x86_64", x64GstURL), ("aarch64", arm64GstURL)] where fm.fileExists(atPath: soURL.path) {
                        let otoolRes = try Self.runTool("/usr/bin/otool", arguments: ["-l", soURL.path])
                        if !otoolRes.output.contains("GStreamer.framework/Versions/Current/lib") {
                            try Self.runTool(
                                "/usr/bin/install_name_tool",
                                arguments: ["-add_rpath", "@loader_path/../../../\(runtimeSubdir)/GStreamer.framework/Versions/Current/lib", soURL.path]
                            )
                        } else {
                            await self.log("\(archLabel) winegstreamer.so rpath already configured.")
                        }
                    }
                    didModifyBundle = true
                }
            }

            if doDxmt {
                if current.isDXMTUpToDate {
                    await self.log("[Skip] DXMT is already up to date (\(current.dxmtVersion)).")
                } else {
                    let dxmtDir = sharedSupport.appendingPathComponent("lib/dxmt", isDirectory: true)
                    let dxmtBackup = URL(fileURLWithPath: Self.componentBackupDir(for: cxPath, component: "dxmt"), isDirectory: true)
                    try Self.backupDirectoryIfNeeded(from: dxmtDir, to: dxmtBackup)

                    await self.log("Resolving latest DXMT release from 3Shain/dxmt...")
                    let release = try? await self.fetchLatestGitHubRelease(repo: "3Shain/dxmt")
                    let tag = release?.tagName ?? "v0.81"
                    let dxmtURL = release?.assets.first(where: { $0.name.hasSuffix(".tar.gz") && !$0.name.localizedCaseInsensitiveContains("debug") })?.browserDownloadURL
                        ?? URL(string: "https://github.com/3Shain/dxmt/releases/download/v0.81/dxmt-v0.81.tar.gz")!
                    await self.log("Downloading & extracting DXMT \(tag) (\(dxmtURL.lastPathComponent))...")
                    let archiveURL = tempRoot.appendingPathComponent("dxmt.tar.gz")
                    let extractDir = tempRoot.appendingPathComponent("dxmt_extract", isDirectory: true)
                    try fm.createDirectory(at: extractDir, withIntermediateDirectories: true)
                    try await self.downloadFile(from: dxmtURL, to: archiveURL)
                    try Self.runTool("/usr/bin/tar", arguments: ["-xzf", archiveURL.path, "-C", extractDir.path])

                    try Self.installDXMTLibraries(from: extractDir, to: dxmtDir, versionTag: tag)
                    await self.log("DXMT \(tag) installed.")
                    didModifyBundle = true
                }
            }

            if doDxvk {
                if current.isDXVKUpToDate {
                    await self.log("[Skip] DXVK is already up to date (\(current.dxvkVersion)).")
                } else {
                    let dxvkDir = sharedSupport.appendingPathComponent("lib/dxvk", isDirectory: true)
                    let dxvkBackup = URL(fileURLWithPath: Self.componentBackupDir(for: cxPath, component: "dxvk"), isDirectory: true)
                    try Self.backupDirectoryIfNeeded(from: dxvkDir, to: dxvkBackup)

                    await self.log("Checking latest macOS DXVK release from Gcenx/DXVK-macOS...")
                    if let release = try? await self.fetchLatestGitHubRelease(repo: "Gcenx/DXVK-macOS"),
                       let dxvkURL = release.assets.first(where: { $0.name.hasSuffix(".tar.gz") })?.browserDownloadURL {
                        await self.log("Downloading & updating DXVK (\(dxvkURL.lastPathComponent))...")
                        let archiveURL = tempRoot.appendingPathComponent("dxvk.tar.gz")
                        let extractDir = tempRoot.appendingPathComponent("dxvk_extract", isDirectory: true)
                        try fm.createDirectory(at: extractDir, withIntermediateDirectories: true)
                        try await self.downloadFile(from: dxvkURL, to: archiveURL)
                        try Self.runTool("/usr/bin/tar", arguments: ["-xzf", archiveURL.path, "-C", extractDir.path])

                        try Self.copyDXVKLibraries(from: extractDir, to: dxvkDir)
                        try release.tagName.write(to: dxvkDir.appendingPathComponent(".bottleutility_version"), atomically: true, encoding: .utf8)
                        await self.log("DXVK \(release.tagName) updated.")
                        didModifyBundle = true
                    }
                }
            }

            if doPerf {
                await self.log("Ensuring WINEMSYNC=1 and ROSETTA_ADVERTISE_AVX=1 on existing bottles...")
                for confURL in Self.bottleConfURLs(in: btlPath) {
                    try Self.updateBottleEnvVar(at: confURL, key: "WINEMSYNC", value: "1")
                    try Self.updateBottleEnvVar(at: confURL, key: "ROSETTA_ADVERTISE_AVX", value: "1")
                }
            }

            if didModifyBundle {
                await self.log("Clearing quarantine, re-signing \(cxName).app & resetting caches...")
                try Self.clearQuarantineAndSign(appPath: cxPath)
            }

            if doFsr4 {
                if current.isFSR4UpToDate {
                    await self.log("[Skip] FSR 4 (FSR4Mac) is already up to date (\(current.fsr4Version)).")
                } else {
                    guard FSR4Integration.isSupportedMacOS else {
                        throw BottleUtilityError.message("FSR 4 (FSR4Mac) requires macOS 26 or newer.")
                    }
                    await self.log("Resolving latest compatible FSR4Mac release from \(FSR4Integration.repo)...")
                    let release = try await self.fetchLatestFSR4MacRelease()
                    guard let fsr4URL = release.assets.first(where: { $0.name.hasPrefix("FSR4-Mac-") && $0.name.hasSuffix(".zip") })?.browserDownloadURL else {
                        throw BottleUtilityError.message("Could not locate FSR4-Mac-*.zip in release \(release.tagName).")
                    }

                    await self.log("Downloading & extracting FSR4Mac \(release.tagName) (\(fsr4URL.lastPathComponent))...")
                    let archiveURL = tempRoot.appendingPathComponent("fsr4mac.zip")
                    let extractDir = tempRoot.appendingPathComponent("fsr4mac_extract", isDirectory: true)
                    try fm.createDirectory(at: extractDir, withIntermediateDirectories: true)
                    try await self.downloadFile(from: fsr4URL, to: archiveURL)
                    try Self.runTool("/usr/bin/ditto", arguments: ["-x", "-k", archiveURL.path, extractDir.path])

                    try await FSR4Integration.install(
                        fromExtractedRoot: extractDir,
                        versionTag: release.tagName,
                        cxAppPath: cxPath,
                        gptkSubdir: gptkSubdir,
                        bottlesPath: btlPath,
                        enablePanel: doFsr4Panel,
                        profile: doFsr4Profile,
                        enableANR: doFsr4ANR,
                        log: { message in await self.log(message) }
                    )
                    await self.log("FSR4Mac \(FSR4Integration.normalizeReleaseTag(release.tagName)) installed.")
                    didModifyBundle = true
                }
            }

            if doAnr {
                if current.hasANRRuntime {
                    await self.log("[Skip] ANR Frame Gen is already installed.")
                } else {
                    try await FSR4Integration.installANRRuntime { message in
                        await self.log(message)
                    }
                }
            }

            if doMvk {
                if current.isMoltenVKUpToDate {
                    await self.log("[Skip] HedgehogWSI MoltenVK is already up to date (\(current.moltenVKVersion)).")
                } else {
                    await self.log("Resolving latest HedgehogWSI release from \(HedgehogIntegration.repo)...")
                    let release = try await self.fetchLatestGitHubRelease(repo: HedgehogIntegration.repo)
                    try await HedgehogIntegration.installMoltenVK(
                        from: release,
                        tempRoot: tempRoot,
                        download: { url, dest in try await self.downloadFile(from: url, to: dest) },
                        log: { message in await self.log(message) }
                    )
                    await self.log("HedgehogWSI MoltenVK \(release.tagName) installed. Enabling Decoupled MoltenVK in existing bottles...")
                    let mvkPath = HedgehogIntegration.managedMoltenVKURL.path
                    for confURL in Self.bottleConfURLs(in: btlPath) {
                        try Self.updateBottleEnvVar(at: confURL, key: "MVK_CONFIG_DECOUPLED_PRESENTATION", value: "1")
                        try Self.updateBottleEnvVar(at: confURL, key: "CX_LIBVULKAN", value: mvkPath)
                    }
                }
            }

            if doAudioFollow {
                if current.isAudioFollowUpToDate {
                    await self.log("[Skip] NotProton Audio is already up to date (\(current.audioFollowVersion)).")
                } else {
                    let spec = BottlePluginIntegration.audioFollow
                    await self.log("Resolving latest \(spec.displayName) release from \(spec.repo)...")
                    let release = try await self.fetchLatestGitHubRelease(repo: spec.repo)
                    try await BottlePluginIntegration.install(
                        spec,
                        from: release,
                        tempRoot: tempRoot,
                        download: { url, dest in try await self.downloadFile(from: url, to: dest) },
                        log: { message in await self.log(message) }
                    )
                    let dylibPath = BottlePluginIntegration.dylibURL(for: spec).path
                    await self.log("\(spec.displayName) \(release.tagName) installed. Enabling in existing bottles...")
                    for confURL in Self.bottleConfURLs(in: btlPath) {
                        try BottlePluginIntegration.updateBottleDyldInsertLibraries(at: confURL, adding: [dylibPath], removing: [])
                    }
                }
            }

            if doUE5Apple7 {
                if current.isUE5Apple7UpToDate {
                    await self.log("[Skip] UE5 Nanite Apple7 (M1) Bridge is already up to date (\(current.ue5Apple7Version)).")
                } else {
                    let spec = BottlePluginIntegration.ue5Apple7
                    await self.log("Resolving latest \(spec.displayName) release from \(spec.repo)...")
                    let release = try await self.fetchLatestGitHubRelease(repo: spec.repo)
                    try await BottlePluginIntegration.install(
                        spec,
                        from: release,
                        tempRoot: tempRoot,
                        download: { url, dest in try await self.downloadFile(from: url, to: dest) },
                        log: { message in await self.log(message) }
                    )
                    let dylibPath = BottlePluginIntegration.dylibURL(for: spec).path
                    await self.log("\(spec.displayName) \(release.tagName) installed. Enabling in existing bottles...")
                    for confURL in Self.bottleConfURLs(in: btlPath) {
                        try BottlePluginIntegration.updateBottleDyldInsertLibraries(at: confURL, adding: [dylibPath], removing: [])
                        try Self.updateBottleEnvVar(at: confURL, key: "D3DM_SUPPORT_DXR", value: "0")
                        try Self.updateBottleEnvVar(at: confURL, key: "D3DM_ENABLE_METALFX", value: "1")
                    }
                }
            }

            if didModifyBundle {
                Self.purgeGStreamerRegistry()
            }
            await self.log("[OK] Bottle Utility patch complete. All components verified.")
        }
    }

    func restoreFSR4() {
        let cxPath = cxAppPath
        let cxName = selectedCrossOverName
        let btlPath = bottlesPath
        let gptkSubdir = Self.appleGptkSubdir(for: cxPath)
        activeTab = .maintenance

        performBackgroundTask {
            await self.log("Removing FSR 4 (FSR4Mac) hook from \(cxName) and bottles...")
            await self.terminateCrossOverProcesses(cxAppPath: cxPath)
            try await FSR4Integration.restore(
                cxAppPath: cxPath,
                gptkSubdir: gptkSubdir,
                bottlesPath: btlPath,
                log: { message in await self.log(message) }
            )
            Self.purgeD3DCaches()
            await self.log("[OK] FSR 4 hook removed and original D3DMetal restored.")
        }
    }

    func removeANR() {
        let btlPath = bottlesPath
        activeTab = .maintenance
        performBackgroundTask {
            await self.log("Removing ANR Frame Generation runtime...")
            try FSR4Integration.removeANRRuntime(bottlesPath: btlPath)
            await self.log("[OK] ANR Frame Generation removed.")
        }
    }

    func removeMoltenVK() {
        let btlPath = bottlesPath
        activeTab = .maintenance
        performBackgroundTask {
            await self.log("Removing HedgehogWSI patched MoltenVK...")
            try HedgehogIntegration.removeMoltenVK(bottlesPath: btlPath)
            await self.log("[OK] HedgehogWSI MoltenVK removed.")
        }
    }

    func restoreDXMT() {
        let cxPath = cxAppPath
        let cxName = selectedCrossOverName
        activeTab = .maintenance
        performBackgroundTask {
            try await self.restoreBackedUpComponent(name: "DXMT", key: "dxmt", targetRelPath: "lib/dxmt", cxPath: cxPath, cxName: cxName)
        }
    }

    func restoreDXVK() {
        let cxPath = cxAppPath
        let cxName = selectedCrossOverName
        activeTab = .maintenance
        performBackgroundTask {
            try await self.restoreBackedUpComponent(name: "DXVK", key: "dxvk", targetRelPath: "lib/dxvk", cxPath: cxPath, cxName: cxName)
        }
    }

    func restoreGStreamer() {
        let cxPath = cxAppPath
        let cxName = selectedCrossOverName
        let runtimeSubdir = Self.runtimeLibSubdir(for: cxPath)
        activeTab = .maintenance
        performBackgroundTask {
            await self.terminateCrossOverProcesses(cxAppPath: cxPath)
            try await self.restoreBackedUpGStreamer(cxPath: cxPath, cxName: cxName, runtimeSubdir: runtimeSubdir)
            try Self.clearQuarantineAndSign(appPath: cxPath)
            Self.purgeGStreamerRegistry()
            await self.log("[OK] Restored stock GStreamer in \(cxName).")
        }
    }

    func undoAllPatches() {
        let cxPath = cxAppPath
        let cxName = selectedCrossOverName
        let btlPath = bottlesPath
        let gptkSubdir = Self.appleGptkSubdir(for: cxPath)
        let runtimeSubdir = Self.runtimeLibSubdir(for: cxPath)
        activeTab = .maintenance

        performBackgroundTask {
            await self.log("Undoing all Bottle Utility patches on \(cxName)...")
            await self.terminateCrossOverProcesses(cxAppPath: cxPath)
            let fm = FileManager.default

            if FSR4Integration.isInstalled(cxAppPath: cxPath, gptkSubdir: gptkSubdir) {
                try await FSR4Integration.restore(cxAppPath: cxPath, gptkSubdir: gptkSubdir, bottlesPath: btlPath, log: { await self.log($0) })
            }
            if FSR4Integration.hasANRRuntime {
                try FSR4Integration.removeANRRuntime(bottlesPath: btlPath)
                await self.log("Removed ANR Frame Generation runtime.")
            }
            if HedgehogIntegration.hasInstalledMoltenVK {
                try HedgehogIntegration.removeMoltenVK(bottlesPath: btlPath)
                await self.log("Removed HedgehogWSI patched MoltenVK.")
            }
            if BottlePluginIntegration.isInstalled(BottlePluginIntegration.audioFollow) {
                try BottlePluginIntegration.remove(BottlePluginIntegration.audioFollow, bottlesPath: btlPath)
                await self.log("Removed NotProton Audio plugin.")
            }
            if BottlePluginIntegration.isInstalled(BottlePluginIntegration.ue5Apple7) {
                try BottlePluginIntegration.remove(BottlePluginIntegration.ue5Apple7, bottlesPath: btlPath)
                await self.log("Removed UE5 Nanite Apple7 (M1) Bridge plugin.")
            }
            if fm.fileExists(atPath: Self.componentBackupDir(for: cxPath, component: "dxmt")) {
                try await self.restoreBackedUpComponent(name: "DXMT", key: "dxmt", targetRelPath: "lib/dxmt", cxPath: cxPath, cxName: cxName, sign: false)
            }
            if fm.fileExists(atPath: Self.componentBackupDir(for: cxPath, component: "dxvk")) {
                try await self.restoreBackedUpComponent(name: "DXVK", key: "dxvk", targetRelPath: "lib/dxvk", cxPath: cxPath, cxName: cxName, sign: false)
            }
            if fm.fileExists(atPath: Self.componentBackupDir(for: cxPath, component: "gstreamer")) {
                try await self.restoreBackedUpGStreamer(cxPath: cxPath, cxName: cxName, runtimeSubdir: runtimeSubdir)
            }
            try Self.clearQuarantineAndSign(appPath: cxPath)
            Self.purgeGStreamerRegistry()
            Self.purgeD3DCaches()
            await self.log("[OK] All Bottle Utility patches undone on \(cxName).")
        }
    }

    private nonisolated func restoreBackedUpComponent(
        name: String,
        key: String,
        targetRelPath: String,
        cxPath: String,
        cxName: String,
        sign: Bool = true
    ) async throws {
        let fm = FileManager.default
        let backupURL = URL(fileURLWithPath: Self.componentBackupDir(for: cxPath, component: key), isDirectory: true)
        guard fm.fileExists(atPath: backupURL.path) else {
            throw BottleUtilityError.message("No \(name) backup found for \(cxName).")
        }
        if sign {
            await self.terminateCrossOverProcesses(cxAppPath: cxPath)
        }
        let targetURL = URL(fileURLWithPath: cxPath)
            .appendingPathComponent("Contents/SharedSupport/CrossOver/\(targetRelPath)", isDirectory: true)
        await self.log("Restoring stock \(name) in \(cxName)...")
        try? fm.removeItem(at: targetURL)
        try Self.runTool("/usr/bin/ditto", arguments: [backupURL.path, targetURL.path])
        try? fm.removeItem(at: backupURL)
        if sign {
            try Self.clearQuarantineAndSign(appPath: cxPath)
            await self.log("[OK] Restored stock \(name) in \(cxName).")
        }
    }

    private nonisolated func restoreBackedUpGStreamer(cxPath: String, cxName: String, runtimeSubdir: String) async throws {
        let fm = FileManager.default
        let backupURL = URL(fileURLWithPath: Self.componentBackupDir(for: cxPath, component: "gstreamer"), isDirectory: true)
        guard fm.fileExists(atPath: backupURL.path) else {
            throw BottleUtilityError.message("No GStreamer backup found for \(cxName).")
        }
        await self.log("Restoring stock GStreamer in \(cxName)...")
        let sharedSupport = URL(fileURLWithPath: cxPath).appendingPathComponent("Contents/SharedSupport/CrossOver", isDirectory: true)
        let runtimeDir = sharedSupport.appendingPathComponent(runtimeSubdir, isDirectory: true)
        let fwURL = runtimeDir.appendingPathComponent("GStreamer.framework", isDirectory: true)
        try? fm.removeItem(at: fwURL)
        try? fm.removeItem(at: runtimeDir.appendingPathComponent("gstreamer-1.0"))
        let backedFw = backupURL.appendingPathComponent("GStreamer.framework")
        if fm.fileExists(atPath: backedFw.path) {
            try Self.runTool("/usr/bin/ditto", arguments: [backedFw.path, fwURL.path])
        }
        let backedSo = backupURL.appendingPathComponent("winegstreamer.so")
        let targetSo = sharedSupport.appendingPathComponent("lib/wine/x86_64-unix/winegstreamer.so")
        if fm.fileExists(atPath: backedSo.path) {
            try? fm.removeItem(at: targetSo)
            try Self.runTool("/usr/bin/ditto", arguments: [backedSo.path, targetSo.path])
        }
        let backedArm64So = backupURL.appendingPathComponent("winegstreamer-aarch64.so")
        let targetArm64So = sharedSupport.appendingPathComponent("lib/wine/aarch64-unix/winegstreamer.so")
        if fm.fileExists(atPath: backedArm64So.path) {
            try? fm.removeItem(at: targetArm64So)
            try Self.runTool("/usr/bin/ditto", arguments: [backedArm64So.path, targetArm64So.path])
        }
        try? fm.removeItem(at: backupURL)
    }

    func applyOptimizations() {
        let enableHUD = toggleMetalHUD
        let enableNvidia = toggleNvidiaSpoof
        let enableGM = toggleGameMode
        let enableAVX = enableAVXAndMSync
        let enableCursorLock = toggleFullscreenCursorLock
        let enableClamshellFix = toggleClamshellFix
        let enableDecoupledMVK = toggleDecoupledMoltenVK
        let enableDXMTAsync = toggleDXMTAsyncPresent
        let enableAudioFollow = toggleAudioFollow
        let enableUE5Apple7 = toggleUE5Apple7
        let enableFSR4Panel = toggleFSR4Panel
        let selectedFSR4Profile = fsr4Profile
        let enableFSR4ANR = toggleFSR4ANR && FSR4Integration.hasANRRuntime
        let cxPath = cxAppPath
        let cxName = selectedCrossOverName
        let btlPath = bottlesPath
        let gptkSubdir = Self.appleGptkSubdir(for: cxPath)

        performBackgroundTask {
            await self.log("Applying bottle optimizations...")
            await self.terminateCrossOverProcesses(cxAppPath: cxPath)
            await self.log("Updating CrossOver bottle configurations...")

            for confURL in Self.bottleConfURLs(in: btlPath) {
                let bottleName = confURL.deletingLastPathComponent().lastPathComponent
                let existing = (try? String(contentsOf: confURL, encoding: .utf8)) ?? ""

                if enableHUD {
                    if !existing.contains("\"MTL_HUD_ENABLED\"") {
                        await self.log("[\(bottleName)] Enabling Metal Performance HUD...")
                    }
                    try Self.updateBottleEnvVar(at: confURL, key: "MTL_HUD_ENABLED", value: "1")
                } else {
                    if existing.contains("\"MTL_HUD_ENABLED\"") {
                        await self.log("[\(bottleName)] Disabling Metal Performance HUD...")
                    }
                    try Self.updateBottleEnvVar(at: confURL, key: "MTL_HUD_ENABLED", value: nil)
                }

                if enableNvidia {
                    if !existing.contains("\"D3DM_VENDOR_ID\"") {
                        await self.log("[\(bottleName)] Setting D3DMetal Vendor to NVIDIA (0x10DE / RTX 4090)...")
                    }
                    try Self.updateBottleEnvVar(at: confURL, key: "D3DM_VENDOR_ID", value: "0x10DE")
                    try Self.updateBottleEnvVar(at: confURL, key: "D3DM_DEVICE_ID", value: "0x2684")
                } else {
                    if existing.contains("\"D3DM_VENDOR_ID\"") {
                        await self.log("[\(bottleName)] Removing NVIDIA D3DMetal spoofing...")
                    }
                    try Self.updateBottleEnvVar(at: confURL, key: "D3DM_VENDOR_ID", value: nil)
                    try Self.updateBottleEnvVar(at: confURL, key: "D3DM_DEVICE_ID", value: nil)
                }

                try Self.updateBottleEnvVar(at: confURL, key: "WINEMSYNC", value: enableAVX ? "1" : nil)
                try Self.updateBottleEnvVar(at: confURL, key: "ROSETTA_ADVERTISE_AVX", value: enableAVX ? "1" : nil)

                let managedMVKURL = FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent("Library/Application Support/BottleUtility/libMoltenVK.dylib")
                let hasManagedMVK = FileManager.default.fileExists(atPath: managedMVKURL.path)
                if hasManagedMVK {
                    try Self.updateBottleEnvVar(at: confURL, key: "MVK_CONFIG_DECOUPLED_PRESENTATION", value: enableDecoupledMVK ? "1" : nil)
                    if enableDecoupledMVK {
                        try Self.updateBottleEnvVar(at: confURL, key: "CX_LIBVULKAN", value: managedMVKURL.path)
                    } else if existing.contains(managedMVKURL.path) {
                        try Self.updateBottleEnvVar(at: confURL, key: "CX_LIBVULKAN", value: nil)
                    }
                } else if existing.contains(managedMVKURL.path) {
                    try Self.updateBottleEnvVar(at: confURL, key: "MVK_CONFIG_DECOUPLED_PRESENTATION", value: nil)
                    try Self.updateBottleEnvVar(at: confURL, key: "CX_LIBVULKAN", value: nil)
                }

                try Self.updateBottleEnvVar(at: confURL, key: "DXMT_ASYNC_PRESENT", value: enableDXMTAsync ? "1" : nil)

                let audioPath = BottlePluginIntegration.dylibURL(for: BottlePluginIntegration.audioFollow).path
                let apple7Path = BottlePluginIntegration.dylibURL(for: BottlePluginIntegration.ue5Apple7).path
                let clamshellPath = BottlePluginIntegration.clamshellFixDestURL.path
                var dyldAdd: [String] = []
                var dyldRemove: [String] = []
                if BottlePluginIntegration.isInstalled(BottlePluginIntegration.audioFollow) && enableAudioFollow {
                    dyldAdd.append(audioPath)
                } else {
                    dyldRemove.append(audioPath)
                }
                if BottlePluginIntegration.isInstalled(BottlePluginIntegration.ue5Apple7) && enableUE5Apple7 {
                    dyldAdd.append(apple7Path)
                    try Self.updateBottleEnvVar(at: confURL, key: "D3DM_SUPPORT_DXR", value: "0")
                    try Self.updateBottleEnvVar(at: confURL, key: "D3DM_ENABLE_METALFX", value: "1")
                } else {
                    dyldRemove.append(apple7Path)
                    if existing.contains(apple7Path) {
                        try Self.updateBottleEnvVar(at: confURL, key: "D3DM_SUPPORT_DXR", value: nil)
                        try Self.updateBottleEnvVar(at: confURL, key: "D3DM_ENABLE_METALFX", value: nil)
                    }
                }
                if enableClamshellFix {
                    try BottlePluginIntegration.installBundledClamshellFix()
                    dyldAdd.append(clamshellPath)
                } else {
                    dyldRemove.append(clamshellPath)
                }
                try BottlePluginIntegration.updateBottleDyldInsertLibraries(at: confURL, adding: dyldAdd, removing: dyldRemove)

                if FSR4Integration.isInstalled(cxAppPath: cxPath, gptkSubdir: gptkSubdir) {
                    try Self.updateBottleEnvVar(at: confURL, key: "FSR4_PANEL", value: enableFSR4Panel ? "1" : nil)
                    try Self.updateBottleEnvVar(at: confURL, key: "FSR4_PROFILE", value: selectedFSR4Profile.envValue)
                    try Self.updateBottleEnvVar(at: confURL, key: "FSR4_FG", value: enableFSR4ANR ? "anr" : nil)
                }

                let userRegURL = confURL.deletingLastPathComponent().appendingPathComponent("user.reg")
                try Self.updateBottleMacDriverCaptureDisplays(at: userRegURL, enabled: enableCursorLock)
            }

            if enableAudioFollow || enableUE5Apple7 || enableClamshellFix {
                if try Self.ensureWineloaderAllowsDyldInsert(cxAppPath: cxPath) {
                    await self.log("Updated \(cxName) wine loader signature (preserving entitlements) so DYLD_INSERT_LIBRARIES dylibs load...")
                }
            }

            let infUpdated = try Self.updateCrossOverInfCaptureDisplays(cxAppPath: cxPath, enabled: enableCursorLock)
            if infUpdated {
                await self.log("\(enableCursorLock ? "Enabled" : "Disabled") Fullscreen Cursor Lock in \(cxName) new-bottle template...")
                try Self.clearQuarantineAndSign(appPath: cxPath)
            }

            if enableGM {
                await self.log("Configuring macOS Game Mode for \(cxName) & game launchers...")
                try Self.setGameCategory(onAppAt: URL(fileURLWithPath: cxPath))
                Self.tagCrossOverGameLaunchers()
                await self.log("macOS Game Mode successfully configured!")
            }

            await self.log("[OK] All optimizations applied successfully.")
        }
    }

    func clearShaderCaches() {
        performBackgroundTask {
            await self.log("Clearing D3DMetal, DXMT & GStreamer caches...")
            Self.purgeGStreamerRegistry()
            Self.purgeD3DCaches()
            await self.log("[OK] Successfully purged GStreamer registry & D3DMetal shader caches.")
        }
    }

    func chooseAndInstallGPTK() {
        guard !isBusy else { return }
        let panel = NSOpenPanel()
        panel.title = "Select Apple Game Porting Toolkit (.dmg)"
        panel.message = "Choose the outer Game Porting Toolkit .dmg or inner Evaluation environment .dmg."
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if let dmgType = UTType(filenameExtension: "dmg") {
            panel.allowedContentTypes = [dmgType]
        }

        if panel.runModal() == .OK, let url = panel.url {
            installGPTK(from: url)
        }
    }

    func installGPTK(from dmgURL: URL) {
        let cxPath = cxAppPath
        let cxName = selectedCrossOverName
        let btlPath = bottlesPath
        let backupDir = Self.gptkBackupDir(for: cxPath)
        let gptkSubdir = Self.appleGptkSubdir(for: cxPath)
        activeTab = .maintenance

        performBackgroundTask {
            await self.log("Installing D3DMetal from \(dmgURL.lastPathComponent) into \(cxName)...")
            await self.terminateCrossOverProcesses(cxAppPath: cxPath)
            if FSR4Integration.isInstalled(cxAppPath: cxPath, gptkSubdir: gptkSubdir) {
                await self.log("Removing existing FSR 4 hook before replacing D3DMetal (re-enable FSR 4 afterwards if needed)...")
                try? await FSR4Integration.restore(
                    cxAppPath: cxPath,
                    gptkSubdir: gptkSubdir,
                    bottlesPath: btlPath,
                    log: { message in await self.log(message) }
                )
            }
            let fm = FileManager.default
            let targetGPTK = URL(fileURLWithPath: cxPath)
                .appendingPathComponent("Contents/SharedSupport/CrossOver/\(gptkSubdir)", isDirectory: true)

            let outerMount = fm.temporaryDirectory.appendingPathComponent("bottleutility_gptk_outer_\(UUID().uuidString)", isDirectory: true)
            var innerMount: URL?
            try fm.createDirectory(at: outerMount, withIntermediateDirectories: true)

            defer {
                if let inner = innerMount {
                    _ = try? Self.runTool("/usr/bin/hdiutil", arguments: ["detach", inner.path, "-force"])
                    try? fm.removeItem(at: inner)
                }
                _ = try? Self.runTool("/usr/bin/hdiutil", arguments: ["detach", outerMount.path, "-force"])
                try? fm.removeItem(at: outerMount)
            }

            await self.log("Mounting \(dmgURL.lastPathComponent)...")
            let yesInput = Data("Y\n".utf8)
            try Self.runTool(
                "/usr/bin/hdiutil",
                arguments: ["attach", dmgURL.path, "-nobrowse", "-readonly", "-noverify", "-mountpoint", outerMount.path],
                input: yesInput
            )

            var foundFramework = Self.findDirectory(named: "D3DMetal.framework", in: outerMount, maxDepth: 5)
            if foundFramework == nil, let nestedDMG = Self.findFirstFile(withExtension: "dmg", in: outerMount, maxDepth: 3) {
                await self.log("Found nested disk image: \(nestedDMG.lastPathComponent). Mounting...")
                let mount = fm.temporaryDirectory.appendingPathComponent("bottleutility_gptk_inner_\(UUID().uuidString)", isDirectory: true)
                try fm.createDirectory(at: mount, withIntermediateDirectories: true)
                innerMount = mount
                try Self.runTool(
                    "/usr/bin/hdiutil",
                    arguments: ["attach", nestedDMG.path, "-nobrowse", "-readonly", "-noverify", "-mountpoint", mount.path],
                    input: yesInput
                )
                foundFramework = Self.findDirectory(named: "D3DMetal.framework", in: mount, maxDepth: 5)
            }

            guard let frameworkURL = foundFramework else {
                throw BottleUtilityError.message("Could not locate D3DMetal.framework inside the selected .dmg.")
            }

            let srcExternal = frameworkURL.deletingLastPathComponent()
            let srcWine = srcExternal.deletingLastPathComponent().appendingPathComponent("wine", isDirectory: true)
            let d3dShared = srcExternal.appendingPathComponent("libd3dshared.dylib")

            guard fm.fileExists(atPath: d3dShared.path), fm.fileExists(atPath: srcWine.path) else {
                throw BottleUtilityError.message("Incomplete GPTK package: expected external/libd3dshared.dylib alongside wine/ shims.")
            }

            let infoPlist = frameworkURL.appendingPathComponent("Resources/Info.plist")
            let plistDict = NSDictionary(contentsOf: infoPlist)
            let newVersion = plistDict?["CFBundleShortVersionString"] as? String ?? "Unknown"
            let minOS = plistDict?["MinimumOSVersion"] as? String
            let currentOS = ProcessInfo.processInfo.operatingSystemVersionString

            await self.log("Detected Apple D3DMetal v\(newVersion) (Minimum macOS: \(minOS ?? "any"), Current macOS: \(currentOS))")

            if let minOS, !Self.isMacOSAtLeast(minOS) {
                throw BottleUtilityError.message("D3DMetal v\(newVersion) requires macOS \(minOS) or newer. Aborting safely.")
            }

            let backupURL = URL(fileURLWithPath: backupDir, isDirectory: true)
            let backupBin = backupURL.appendingPathComponent("external/D3DMetal.framework/D3DMetal")
            let customMarker = targetGPTK.appendingPathComponent(".bottleutility_gptk_installed")
            let shouldRefreshBackup = !fm.fileExists(atPath: backupBin.path) || !fm.fileExists(atPath: customMarker.path)
            if shouldRefreshBackup && fm.fileExists(atPath: targetGPTK.path) {
                await self.log("Backing up stock CrossOver D3DMetal to \(backupDir)...")
                try? fm.removeItem(at: backupURL)
                try fm.createDirectory(at: backupURL, withIntermediateDirectories: true)
                try Self.runTool("/usr/bin/ditto", arguments: [targetGPTK.path, backupURL.path])
            } else {
                await self.log("Preserving existing stock D3DMetal backup.")
            }

            await self.log("Installing matched external/ and wine/ GPTK runtime into \(cxPath)...")
            try fm.createDirectory(at: targetGPTK, withIntermediateDirectories: true)
            let destExternal = targetGPTK.appendingPathComponent("external", isDirectory: true)
            let destWine = targetGPTK.appendingPathComponent("wine", isDirectory: true)
            try? fm.removeItem(at: destExternal)
            try? fm.removeItem(at: destWine)
            try Self.runTool("/usr/bin/ditto", arguments: [srcExternal.path, destExternal.path])
            try Self.runTool("/usr/bin/ditto", arguments: [srcWine.path, destWine.path])
            try newVersion.write(to: customMarker, atomically: true, encoding: .utf8)

            await self.log("Clearing quarantine, re-signing \(cxName), and purging D3DMetal shader caches...")
            try Self.clearQuarantineAndSign(appPath: cxPath, quarantineTarget: targetGPTK.path)
            Self.purgeD3DCaches()

            await self.log("[OK] Installed Apple D3DMetal v\(newVersion) cleanly! Use 'Restore Original' anytime to revert.")
        }
    }

    func restoreD3DMetal() {
        let cxPath = cxAppPath
        let cxName = selectedCrossOverName
        let btlPath = bottlesPath
        let backupDir = Self.gptkBackupDir(for: cxPath)
        let gptkSubdir = Self.appleGptkSubdir(for: cxPath)
        activeTab = .maintenance

        performBackgroundTask {
            await self.log("Restoring original stock D3DMetal for \(cxName)...")
            await self.terminateCrossOverProcesses(cxAppPath: cxPath)
            if FSR4Integration.isInstalled(cxAppPath: cxPath, gptkSubdir: gptkSubdir) {
                await self.log("Cleaning up FSR 4 hook configuration...")
                FSR4Integration.cleanupBeforeGPTKSwap(cxAppPath: cxPath, gptkSubdir: gptkSubdir, bottlesPath: btlPath)
            }
            let fm = FileManager.default
            let backupURL = URL(fileURLWithPath: backupDir, isDirectory: true)
            let backupExternal = backupURL.appendingPathComponent("external", isDirectory: true)
            let backupWine = backupURL.appendingPathComponent("wine", isDirectory: true)
            guard fm.fileExists(atPath: backupExternal.path), fm.fileExists(atPath: backupWine.path) else {
                throw BottleUtilityError.message("No stock D3DMetal backup found at \(backupDir).")
            }

            let targetGPTK = URL(fileURLWithPath: cxPath)
                .appendingPathComponent("Contents/SharedSupport/CrossOver/\(gptkSubdir)", isDirectory: true)
            let destExternal = targetGPTK.appendingPathComponent("external", isDirectory: true)
            let destWine = targetGPTK.appendingPathComponent("wine", isDirectory: true)

            await self.log("Restoring backed-up apple_gptk into \(cxPath)...")
            try? fm.removeItem(at: destExternal)
            try? fm.removeItem(at: destWine)
            try Self.runTool("/usr/bin/ditto", arguments: [backupExternal.path, destExternal.path])
            try Self.runTool("/usr/bin/ditto", arguments: [backupWine.path, destWine.path])
            try? fm.removeItem(at: targetGPTK.appendingPathComponent(".bottleutility_gptk_installed"))

            await self.log("Clearing quarantine, re-signing \(cxName), and purging D3DMetal shader caches...")
            try Self.clearQuarantineAndSign(appPath: cxPath, quarantineTarget: targetGPTK.path)
            Self.purgeD3DCaches()

            await self.log("[OK] Original stock D3DMetal restored.")
        }
    }

    // MARK: - Swift Native Helpers

    nonisolated private func fetchLatestGitHubRelease(repo: String) async throws -> GitHubRelease {
        guard let url = URL(string: "https://api.github.com/repos/\(repo)/releases/latest") else {
            throw BottleUtilityError.message("Invalid GitHub repository: \(repo)")
        }
        var request = URLRequest(url: url)
        request.setValue("BottleUtility", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw BottleUtilityError.message("GitHub API returned HTTP \(http.statusCode) for \(repo)")
        }
        return try JSONDecoder().decode(GitHubRelease.self, from: data)
    }

    // pikandchute/fsr4-native-macos v5.0+ switched to OmniScale / MFXSwitchRuntime (.pkg installer).
    // Resolve the newest release that still ships the compatible FSR4-Mac-*.zip CrossOver payload.
    nonisolated private func fetchLatestFSR4MacRelease() async throws -> GitHubRelease {
        guard let url = URL(string: "https://api.github.com/repos/\(FSR4Integration.repo)/releases?per_page=30") else {
            throw BottleUtilityError.message("Invalid GitHub repository: \(FSR4Integration.repo)")
        }
        var request = URLRequest(url: url)
        request.setValue("BottleUtility", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw BottleUtilityError.message("GitHub API returned HTTP \(http.statusCode) for \(FSR4Integration.repo)")
        }
        let releases = try JSONDecoder().decode([GitHubRelease].self, from: data)
        guard let match = releases.first(where: { release in
            release.assets.contains(where: { $0.name.hasPrefix("FSR4-Mac-") && $0.name.hasSuffix(".zip") })
        }) else {
            throw BottleUtilityError.message("Could not locate any compatible FSR4-Mac-*.zip release in \(FSR4Integration.repo).")
        }
        return match
    }

    nonisolated private func downloadFile(from url: URL, to destination: URL) async throws {
        var request = URLRequest(url: url)
        request.setValue("BottleUtility", forHTTPHeaderField: "User-Agent")
        let (tempURL, response) = try await URLSession.shared.download(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw BottleUtilityError.message("Download failed with HTTP \(http.statusCode) for \(url.lastPathComponent)")
        }
        let fm = FileManager.default
        try? fm.removeItem(at: destination)
        try fm.moveItem(at: tempURL, to: destination)
    }

    nonisolated private func terminateCrossOverProcesses(cxAppPath: String) async {
        let cxURL = URL(fileURLWithPath: cxAppPath)
        if let bundle = Bundle(url: cxURL), let bundleID = bundle.bundleIdentifier {
            let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            if !apps.isEmpty {
                await log("Closing \(cxURL.deletingPathExtension().lastPathComponent) and running Wine processes...")
                for app in apps {
                    app.forceTerminate()
                }
            }
        }
        _ = try? Self.runTool("/usr/bin/killall", arguments: ["wineloader", "wineserver"])
        try? await Task.sleep(nanoseconds: 1_000_000_000)
    }

    @discardableResult
    nonisolated static func runTool(
        _ executablePath: String,
        arguments: [String],
        input: Data? = nil
    ) throws -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments

        let outPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = outPipe

        if let input {
            let inPipe = Pipe()
            process.standardInput = inPipe
            try process.run()
            inPipe.fileHandleForWriting.write(input)
            try? inPipe.fileHandleForWriting.close()
        } else {
            try process.run()
        }

        let data = outPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let output = String(data: data, encoding: .utf8) ?? ""
        if process.terminationStatus != 0 {
            let toolName = URL(fileURLWithPath: executablePath).lastPathComponent
            let detail = output.trimmingCharacters(in: .whitespacesAndNewlines)
            throw BottleUtilityError.message(detail.isEmpty ? "\(toolName) exited with code \(process.terminationStatus)" : "\(toolName): \(detail)")
        }
        return (process.terminationStatus, output)
    }

    nonisolated static func bottleConfURLs(in bottlesPath: String) -> [URL] {
        let fm = FileManager.default
        let root = URL(fileURLWithPath: bottlesPath, isDirectory: true)
        guard let items = try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) else {
            return []
        }
        return items.compactMap { dir in
            let conf = dir.appendingPathComponent("cxbottle.conf")
            return fm.fileExists(atPath: conf.path) ? conf : nil
        }
    }

    nonisolated static func updateBottleEnvVar(at confURL: URL, key: String, value: String?) throws {
        let content = try String(contentsOf: confURL, encoding: .utf8)
        var lines = content.components(separatedBy: .newlines)
        let prefix = "\"\(key)\""

        lines.removeAll { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            return trimmed.hasPrefix(prefix) && trimmed.contains("=")
        }

        if let value {
            let newLine = "\"\(key)\" = \"\(value)\""
            if let envIdx = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "[EnvironmentVariables]" }) {
                lines.insert(newLine, at: envIdx + 1)
            } else {
                lines.append("")
                lines.append("[EnvironmentVariables]")
                lines.append(newLine)
            }
        }

        let updated = lines.joined(separator: "\n")
        if updated != content {
            try updated.write(to: confURL, atomically: true, encoding: .utf8)
        }
    }

    nonisolated static func updateBottleMacDriverCaptureDisplays(at userRegURL: URL, enabled: Bool) throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath: userRegURL.path) else { return }
        var content = try String(contentsOf: userRegURL, encoding: .utf8)
        let lines = content.components(separatedBy: "\n")
        var filtered: [String] = []
        var inMacDriver = false
        var inserted = false

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") {
                if inMacDriver && enabled && !inserted {
                    filtered.append(#""CaptureDisplaysForFullscreen"="Y""#)
                    inserted = true
                }
                inMacDriver = trimmed.hasPrefix("[Software\\\\Wine\\\\Mac Driver]")
                filtered.append(line)
                continue
            }

            if inMacDriver && trimmed.hasPrefix(#""CaptureDisplaysForFullscreen"="#) {
                if enabled && !inserted {
                    filtered.append(#""CaptureDisplaysForFullscreen"="Y""#)
                    inserted = true
                }
                continue
            }

            filtered.append(line)
        }

        if inMacDriver && enabled && !inserted {
            filtered.append(#""CaptureDisplaysForFullscreen"="Y""#)
            inserted = true
        }

        if enabled && !inserted {
            if let last = filtered.last, !last.isEmpty {
                filtered.append("")
            }
            filtered.append("[Software\\\\Wine\\\\Mac Driver]")
            filtered.append(#""CaptureDisplaysForFullscreen"="Y""#)
        }

        content = filtered.joined(separator: "\n")
        try content.write(to: userRegURL, atomically: true, encoding: .utf8)
    }

    @discardableResult
    nonisolated static func updateCrossOverInfCaptureDisplays(cxAppPath: String, enabled: Bool) throws -> Bool {
        let infURL = URL(fileURLWithPath: cxAppPath)
            .appendingPathComponent("Contents/SharedSupport/CrossOver/share/crossover/bottle_data/crossover.inf")
        guard FileManager.default.fileExists(atPath: infURL.path) else { return false }

        let original = try String(contentsOf: infURL, encoding: .utf8)
        let entry = #"HKCU,"Software\Wine\Mac Driver","CaptureDisplaysForFullscreen",2,"Y""#
        var updated = original

        if enabled {
            if !original.contains(entry) {
                if let range = updated.range(of: "[ODBCReg]") {
                    updated.insert(contentsOf: "\(entry)\n\n", at: range.lowerBound)
                } else {
                    updated += "\n\(entry)\n"
                }
            }
        } else {
            let lines = updated.components(separatedBy: "\n").filter {
                !$0.contains(#""CaptureDisplaysForFullscreen""#)
            }
            updated = lines.joined(separator: "\n")
        }

        guard updated != original else { return false }
        try updated.write(to: infURL, atomically: true, encoding: .utf8)
        return true
    }

    nonisolated static func readD3DMetalVersion(at frameworkPath: String) -> String? {
        for plistName in ["Info.plist", "version.plist"] {
            let plistPath = "\(frameworkPath)/Resources/\(plistName)"
            if let dict = NSDictionary(contentsOfFile: plistPath),
               let ver = dict["CFBundleShortVersionString"] as? String,
               !ver.isEmpty {
                return ver
            }
        }
        return nil
    }

    nonisolated static func installDXMTLibraries(from extractDir: URL, to dxmtDir: URL, versionTag: String) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: dxmtDir, withIntermediateDirectories: true)

        // Clean up any stale versioned subdirectories left by older extractions (e.g. lib/dxmt/v0.80)
        if let existing = try? fm.contentsOfDirectory(at: dxmtDir, includingPropertiesForKeys: nil) {
            for item in existing where item.lastPathComponent.hasPrefix("v") {
                try? fm.removeItem(at: item)
            }
        }

        // DXMT archives wrap files inside a top-level version directory (e.g. v0.81/)
        let topEntries = (try? fm.contentsOfDirectory(at: extractDir, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        let payloadRoot: URL
        if topEntries.count == 1,
           (try? topEntries[0].resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
            payloadRoot = topEntries[0]
        } else {
            payloadRoot = extractDir
        }

        let archFolders = ["x86_64-windows", "i386-windows", "x86_64-unix", "aarch64-windows", "aarch64-unix"]
        for folder in archFolders {
            let srcDir = payloadRoot.appendingPathComponent(folder, isDirectory: true)
            guard fm.fileExists(atPath: srcDir.path) else { continue }
            let dstDir = dxmtDir.appendingPathComponent(folder, isDirectory: true)
            try fm.createDirectory(at: dstDir, withIntermediateDirectories: true)

            if let files = try? fm.contentsOfDirectory(at: srcDir, includingPropertiesForKeys: nil) {
                for file in files {
                    let dstFile = dstDir.appendingPathComponent(file.lastPathComponent)
                    try? fm.removeItem(at: dstFile)
                    try fm.copyItem(at: file, to: dstFile)
                }
            }
        }

        try versionTag.write(to: dxmtDir.appendingPathComponent(".bottleutility_version"), atomically: true, encoding: .utf8)
    }

    nonisolated static func copyDXVKLibraries(from extractDir: URL, to dxvkDir: URL) throws {
        let fm = FileManager.default
        let x64Dest = dxvkDir.appendingPathComponent("x86_64-windows", isDirectory: true)
        let x32Dest = dxvkDir.appendingPathComponent("i386-windows", isDirectory: true)
        try fm.createDirectory(at: x64Dest, withIntermediateDirectories: true)
        try fm.createDirectory(at: x32Dest, withIntermediateDirectories: true)

        if let enumerator = fm.enumerator(at: extractDir, includingPropertiesForKeys: nil) {
            for case let fileURL as URL in enumerator where fileURL.pathExtension.lowercased() == "dll" {
                let parent = fileURL.deletingLastPathComponent().lastPathComponent.lowercased()
                if parent == "x64" || parent == "x86_64-windows" {
                    let dest = x64Dest.appendingPathComponent(fileURL.lastPathComponent)
                    try? fm.removeItem(at: dest)
                    try fm.copyItem(at: fileURL, to: dest)
                } else if parent == "x32" || parent == "i386-windows" {
                    let dest = x32Dest.appendingPathComponent(fileURL.lastPathComponent)
                    try? fm.removeItem(at: dest)
                    try fm.copyItem(at: fileURL, to: dest)
                }
            }
        }
    }

    nonisolated static func tagCrossOverGameLaunchers() {
        let fm = FileManager.default
        let crossOverAppsDir = fm.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications/CrossOver", isDirectory: true)
        if let enumerator = fm.enumerator(at: crossOverAppsDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            for case let url as URL in enumerator where url.pathExtension == "app" {
                enumerator.skipDescendants()
                try? setGameCategory(onAppAt: url)
            }
        }
    }

    nonisolated static func setGameCategory(onAppAt appURL: URL) throws {
        let plistURL = appURL.appendingPathComponent("Contents/Info.plist")
        guard FileManager.default.fileExists(atPath: plistURL.path) else { return }
        let data = try Data(contentsOf: plistURL)
        var format: PropertyListSerialization.PropertyListFormat = .xml
        guard var plist = try PropertyListSerialization.propertyList(from: data, options: [.mutableContainersAndLeaves], format: &format) as? [String: Any] else {
            return
        }
        if (plist["LSApplicationCategoryType"] as? String) != "public.app-category.games" {
            plist["LSApplicationCategoryType"] = "public.app-category.games"
            let outData = try PropertyListSerialization.data(fromPropertyList: plist, format: format, options: 0)
            try outData.write(to: plistURL, options: .atomic)
        }
        try runTool("/usr/bin/codesign", arguments: ["--force", "--deep", "--sign", "-", appURL.path])
        _ = try? runTool(
            "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister",
            arguments: ["-f", appURL.path]
        )
    }

    nonisolated static func clearQuarantineAndSign(appPath: String, quarantineTarget: String? = nil) throws {
        try runTool("/usr/bin/xattr", arguments: ["-cr", quarantineTarget ?? appPath])
        try runTool("/usr/bin/codesign", arguments: ["--force", "--deep", "--sign", "-", appPath])
    }

    /// Strips Hardened Runtime from CrossOver's `wine` loader while preserving its entitlements,
    /// so macOS `dyld` does not ignore `DYLD_INSERT_LIBRARIES` (`NotProtonAudio`, `ClamshellFix`, etc.).
    nonisolated static func ensureWineloaderAllowsDyldInsert(cxAppPath: String) throws -> Bool {
        let fm = FileManager.default
        let winePaths = [
            "\(cxAppPath)/Contents/SharedSupport/CrossOver/lib/wine/x86_64-unix/wine",
            "\(cxAppPath)/Contents/SharedSupport/CrossOver/lib/wine/aarch64-unix/wine"
        ]
        var updated = false
        for path in winePaths where fm.fileExists(atPath: path) {
            let info = (try? runTool("/usr/bin/codesign", arguments: ["-dv", path]).output) ?? ""
            if info.contains("flags=0x10000(runtime)") || info.contains("(runtime)") {
                try runTool("/usr/bin/codesign", arguments: ["--force", "--sign", "-", "--preserve-metadata=entitlements", path])
                updated = true
            }
        }
        return updated
    }

    nonisolated static func purgeGStreamerRegistry() {
        let fm = FileManager.default
        let cxSupportDir = fm.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/CrossOver", isDirectory: true)
        if let entries = try? fm.contentsOfDirectory(at: cxSupportDir, includingPropertiesForKeys: nil) {
            for entry in entries where entry.lastPathComponent.hasPrefix("gstreamer-1.0-registry.") && entry.pathExtension == "bin" {
                try? fm.removeItem(at: entry)
            }
        }
    }

    nonisolated static func purgeD3DCaches() {
        let fm = FileManager.default
        let varFolders = URL(fileURLWithPath: "/var/folders", isDirectory: true)
        if let enumerator = fm.enumerator(at: varFolders, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            for case let url as URL in enumerator {
                if url.lastPathComponent.lowercased().contains("d3dm") {
                    try? fm.removeItem(at: url)
                    enumerator.skipDescendants()
                }
            }
        }
    }

    nonisolated static func findDirectory(named name: String, in root: URL, maxDepth: Int) -> URL? {
        let fm = FileManager.default
        let baseDepth = root.pathComponents.count
        guard let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else {
            return nil
        }
        for case let url as URL in enumerator {
            let depth = url.pathComponents.count - baseDepth
            if depth > maxDepth {
                enumerator.skipDescendants()
                continue
            }
            if url.lastPathComponent == name, (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                return url
            }
        }
        return nil
    }

    nonisolated static func findFirstFile(withExtension ext: String, in root: URL, maxDepth: Int) -> URL? {
        let fm = FileManager.default
        let baseDepth = root.pathComponents.count
        guard let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) else {
            return nil
        }
        for case let url as URL in enumerator {
            let depth = url.pathComponents.count - baseDepth
            if depth > maxDepth {
                enumerator.skipDescendants()
                continue
            }
            if url.pathExtension.lowercased() == ext.lowercased(),
               (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
                return url
            }
        }
        return nil
    }

    nonisolated static func isMacOSAtLeast(_ versionString: String) -> Bool {
        let parts = versionString.split(separator: ".").compactMap { Int($0) }
        guard !parts.isEmpty else { return true }
        let version = OperatingSystemVersion(
            majorVersion: parts[0],
            minorVersion: parts.count > 1 ? parts[1] : 0,
            patchVersion: parts.count > 2 ? parts[2] : 0
        )
        return ProcessInfo.processInfo.isOperatingSystemAtLeast(version)
    }
}

// MARK: - Main Content View

private enum UndoAction: String, Identifiable {
    case dxmt, dxvk, gstreamer, fsr4, anr, moltenvk, d3dmetal, all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dxmt: return "Undo DXMT Patch?"
        case .dxvk: return "Undo DXVK Patch?"
        case .gstreamer: return "Undo GStreamer + FFmpeg Patch?"
        case .fsr4: return "Undo FSR 4 (FSR4Mac) Patch?"
        case .anr: return "Undo ANR Frame Generation?"
        case .moltenvk: return "Remove HedgehogWSI MoltenVK?"
        case .d3dmetal: return "Restore Stock Apple D3DMetal?"
        case .all: return "Undo All Bottle Utility Patches?"
        }
    }

    var buttonTitle: String {
        self == .all ? "Undo All Patches" : "Undo"
    }

    func message(crossOverName: String, d3dMetalBackupVersion: String) -> String {
        switch self {
        case .dxmt: return "Restores the backed-up stock DXMT libraries in \(crossOverName)."
        case .dxvk: return "Restores the backed-up stock DXVK libraries in \(crossOverName)."
        case .gstreamer: return "Restores the backed-up stock GStreamer runtime and winegstreamer.so in \(crossOverName)."
        case .fsr4: return "Restores the original D3DMetal binary in \(crossOverName) and removes FSR4_* keys from your bottles."
        case .anr: return "Removes the compiled ANR Frame Generation runtime and clears FSR4_FG from your bottles."
        case .moltenvk: return "Removes the managed HedgehogWSI libMoltenVK.dylib and disables Decoupled MoltenVK in your bottles."
        case .d3dmetal: return "Replaces the custom GPTK runtime in \(crossOverName) with your backed-up stock D3DMetal (\(d3dMetalBackupVersion)) and clears D3DMetal shader caches."
        case .all: return "Restores backed-up stock DXMT, DXVK, GStreamer, and D3DMetal in \(crossOverName), and removes FSR 4, ANR, HedgehogWSI MoltenVK, NotProton Audio, and UE5 Apple7 runtimes."
        }
    }
}

struct ContentView: View {
    @StateObject private var vm = BottleUtilityViewModel()
    @State private var isConfirmingCachePurge = false
    @State private var pendingUndo: UndoAction? = nil

    var body: some View {
        NavigationSplitView {
            List(ActiveTab.allCases, selection: $vm.activeTab) { tab in
                Label(tab.rawValue, systemImage: tab.iconName)
                    .tag(tab)
            }
            .navigationSplitViewColumnWidth(min: 170, ideal: 190, max: 220)
        } detail: {
            detailView
                .navigationTitle(vm.activeTab.rawValue)
                .navigationSubtitle("\(vm.selectedCrossOverName) • v\(vm.status.versionString) • \(vm.status.bottleCount) Bottle\(vm.status.bottleCount == 1 ? "" : "s")")
        }
        .frame(minWidth: 720, idealWidth: 760, minHeight: 740, idealHeight: 780)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if vm.installedCrossOvers.count > 1 {
                    Picker("CrossOver", selection: $vm.selectedCrossOverPath) {
                        ForEach(vm.installedCrossOvers) { installation in
                            Text(installation.displayName).tag(installation.path)
                        }
                    }
                    .pickerStyle(.menu)
                    .disabled(vm.isBusy)
                    .onChange(of: vm.selectedCrossOverPath) { _ in
                        vm.refreshStatus()
                    }
                }

                Button(action: { vm.refreshStatus() }) {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(vm.isBusy)
                .help("Refresh status (⌘R)")

                if vm.activeTab == .optimizations {
                    Button(action: { vm.applyOptimizations() }) {
                        HStack(spacing: 6) {
                            if vm.isBusy {
                                ProgressView().controlSize(.small)
                            }
                            Text(vm.isBusy ? "Applying…" : "Apply Tweaks")
                        }
                        .padding(.horizontal, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .help("Apply selected bottle and runtime tweaks")
                    .disabled(vm.isBusy || !vm.status.crossoverExists)
                }
            }
        }
        .confirmationDialog(
            "Purge Shader and Registry Caches?",
            isPresented: $isConfirmingCachePurge,
            titleVisibility: .visible
        ) {
            Button("Purge Caches", role: .destructive) {
                vm.clearShaderCaches()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The caches will be rebuilt as you use CrossOver. This can make the next game launch take longer.")
        }
        .confirmationDialog(
            pendingUndo?.title ?? "",
            isPresented: Binding(
                get: { pendingUndo != nil },
                set: { if !$0 { pendingUndo = nil } }
            ),
            titleVisibility: .visible,
            presenting: pendingUndo
        ) { action in
            Button(action.buttonTitle, role: .destructive) {
                switch action {
                case .dxmt: vm.restoreDXMT()
                case .dxvk: vm.restoreDXVK()
                case .gstreamer: vm.restoreGStreamer()
                case .fsr4: vm.restoreFSR4()
                case .anr: vm.removeANR()
                case .moltenvk: vm.removeMoltenVK()
                case .d3dmetal: vm.restoreD3DMetal()
                case .all: vm.undoAllPatches()
                }
                pendingUndo = nil
            }
            Button("Cancel", role: .cancel) { pendingUndo = nil }
        } message: { action in
            Text(action.message(crossOverName: vm.selectedCrossOverName, d3dMetalBackupVersion: vm.status.d3dMetalBackupVersion))
        }
        .onAppear {
            vm.refreshStatus()
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch vm.activeTab {
        case .patcher:
            patcherView
        case .optimizations:
            optimizationsView
        case .maintenance:
            maintenanceView
        }
    }

    private func statusBadge(text: String, ok: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.caption)
                .foregroundStyle(ok ? .green : .orange)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(.quaternary.opacity(0.6), in: Capsule())
    }

    private func patchRow(
        _ title: String,
        subtitle: String,
        statusText: String,
        ok: Bool,
        isOn: Binding<Bool>,
        disabled: Bool = false,
        undoAction: UndoAction? = nil,
        help: String? = nil
    ) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            statusBadge(text: statusText, ok: ok)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .disabled(vm.isBusy || disabled)
        }
        .help(help ?? subtitle)
        .contextMenu {
            if let undoAction {
                Button(undoAction.title.replacingOccurrences(of: "?", with: "…"), role: .destructive) {
                    pendingUndo = undoAction
                }
                .disabled(vm.isBusy || !vm.status.crossoverExists)
            }
        }
    }

    private var patcherView: some View {
        Form {
            Section {
                patchRow(
                    "DXMT",
                    subtitle: "DirectX 11 to Metal",
                    statusText: vm.status.dxmtVersion,
                    ok: vm.status.isDXMTUpToDate,
                    isOn: $vm.updateDXMT,
                    undoAction: vm.status.hasDXMTBackup ? .dxmt : nil
                )
                patchRow(
                    "DXVK-macOS",
                    subtitle: "DirectX 10 / 11 to Vulkan",
                    statusText: vm.status.dxvkVersion,
                    ok: vm.status.isDXVKUpToDate,
                    isOn: $vm.updateDXVK,
                    undoAction: vm.status.hasDXVKBackup ? .dxvk : nil
                )
                patchRow(
                    "GStreamer + FFmpeg",
                    subtitle: "winegstreamer.so: \(vm.status.hasRpath ? "Linked" : "Unpatched")",
                    statusText: vm.status.gstreamerVersion,
                    ok: vm.status.isGStreamerUpToDate && vm.status.hasRpath,
                    isOn: $vm.updateGStreamer,
                    undoAction: vm.status.hasGStreamerBackup ? .gstreamer : nil
                )
            } header: {
                HStack {
                    Text("\(vm.selectedCrossOverName) Core Runtime")
                    Spacer()
                    statusBadge(text: vm.status.runtimeStatusText, ok: vm.status.isReady)
                }
            }

            Section("Graphics & System Extensions") {
                patchRow(
                    "FSR 4 (FSR4Mac)",
                    subtitle: "DLSS-to-FSR4 upscaling (macOS 26+)",
                    statusText: vm.status.fsr4Version,
                    ok: vm.status.isFSR4UpToDate,
                    isOn: $vm.updateFSR4,
                    disabled: !FSR4Integration.isSupportedMacOS,
                    undoAction: vm.status.hasFSR4 ? .fsr4 : nil,
                    help: "Downloads pikandchute/fsr4-native-macos, patches D3DMetal.framework, and enables DLSS-to-FSR4 upscaling in bottles (requires macOS 26+)."
                )
                patchRow(
                    "ANR Frame Gen (2×/3×)",
                    subtitle: "Metal frame generation runtime (macOS 26+)",
                    statusText: vm.status.hasANRRuntime ? "Installed" : "Not Installed",
                    ok: vm.status.hasANRRuntime,
                    isOn: $vm.updateANR,
                    disabled: !FSR4Integration.isSupportedMacOS,
                    undoAction: vm.status.hasANRRuntime ? .anr : nil,
                    help: "Downloads and compiles the ANR FG-V.B20 Metal runtime into Application Support/fsr4-native-macos/ANR (requires macOS 26+, Xcode Metal Toolchain, spirv-cross, and zstd)."
                )
                patchRow(
                    "HedgehogWSI MoltenVK",
                    subtitle: "Decoupled VSync-off Vulkan / DX9 / DXVK",
                    statusText: vm.status.moltenVKVersion,
                    ok: vm.status.isMoltenVKUpToDate,
                    isOn: $vm.updateMoltenVK,
                    undoAction: vm.status.hasPatchedMoltenVK ? .moltenvk : nil,
                    help: "Downloads and SHA-256 verifies the latest universal libMoltenVK.dylib from masterhej/HedgehogWSI into Application Support/BottleUtility and enables Decoupled MoltenVK in bottles (VSync-off Vulkan/DX9/DXVK)."
                )
                patchRow(
                    "NotProton Audio",
                    subtitle: "CoreAudio output routing",
                    statusText: vm.status.audioFollowVersion,
                    ok: vm.status.isAudioFollowUpToDate,
                    isOn: $vm.updateAudioFollow,
                    help: "Downloads and SHA-256 verifies NotProtonAudio.dylib from woahitsraj/notproton-audio into Application Support/BottleUtility so Wine CoreAudio follows macOS Control Center output changes under Rosetta."
                )
                patchRow(
                    "UE5 Nanite Apple7 (M1)",
                    subtitle: "SM6 64-bit atomics bridge for Apple M1",
                    statusText: vm.status.ue5Apple7Version,
                    ok: vm.status.isUE5Apple7UpToDate,
                    isOn: $vm.updateUE5Apple7,
                    help: BottlePluginIntegration.isApple7GPU
                        ? "Downloads ue5-d3dmetal-apple7.dylib from MRFOX1230/ue5-d3dmetal-apple7 into Application Support/BottleUtility to enable UE5 SM6 Nanite on Apple M1 (Apple7) GPUs."
                        : "Downloads ue5-d3dmetal-apple7.dylib from MRFOX1230/ue5-d3dmetal-apple7. Intended for Apple M1 (Apple7) GPUs; M2+ GPUs already have native 64-bit atomics."
                )
            }

            Section {
                LabeledContent {
                    Button("Select .dmg…") {
                        vm.chooseAndInstallGPTK()
                    }
                    .disabled(vm.isBusy || !vm.status.crossoverExists)
                } label: {
                    Text("Upgrade from Apple GPTK .dmg")
                    Text("Automatically handles nested .dmg images, backs up stock D3DMetal, and swaps matched external + wine shims")
                }

                if vm.status.hasD3DMetalBackup {
                    LabeledContent {
                        HStack(spacing: 12) {
                            Text(vm.status.d3dMetalBackupVersion)
                                .foregroundStyle(.secondary)
                            Button("Undo", role: .destructive) {
                                pendingUndo = .d3dmetal
                            }
                            .disabled(vm.isBusy || !vm.status.crossoverExists)
                        }
                    } label: {
                        Text("Stock D3DMetal Backup")
                        Text("Revert \(vm.selectedCrossOverName) to its original Apple D3DMetal")
                    }
                }
            } header: {
                HStack {
                    Text("Apple D3DMetal (GPTK)")
                    Spacer()
                    statusBadge(text: vm.status.d3dMetalVersion, ok: vm.status.hasD3DMetal)
                }
            }

            Section {
                HStack {
                    if vm.status.hasAnyUndoablePatch {
                        Menu("Undo…") {
                            Button("Undo All Patches…", role: .destructive) {
                                pendingUndo = .all
                            }
                            Divider()
                            if vm.status.hasDXMTBackup {
                                Button("Restore Stock DXMT…") { pendingUndo = .dxmt }
                            }
                            if vm.status.hasDXVKBackup {
                                Button("Restore Stock DXVK…") { pendingUndo = .dxvk }
                            }
                            if vm.status.hasGStreamerBackup {
                                Button("Restore Stock GStreamer…") { pendingUndo = .gstreamer }
                            }
                            if vm.status.hasFSR4 {
                                Button("Remove FSR 4 (FSR4Mac)…") { pendingUndo = .fsr4 }
                            }
                            if vm.status.hasANRRuntime {
                                Button("Remove ANR Frame Gen…") { pendingUndo = .anr }
                            }
                            if vm.status.hasPatchedMoltenVK {
                                Button("Remove HedgehogWSI MoltenVK…") { pendingUndo = .moltenvk }
                            }
                            if vm.status.hasD3DMetalBackup {
                                Button("Restore Stock D3DMetal…") { pendingUndo = .d3dmetal }
                            }
                        }
                        .fixedSize()
                        .disabled(vm.isBusy || !vm.status.crossoverExists)
                    }
                    Spacer()
                    Button(action: { vm.runPatch() }) {
                        HStack(spacing: 6) {
                            if vm.isBusy {
                                ProgressView().controlSize(.small)
                            }
                            Text(vm.isBusy ? "Patching…" : (vm.status.isReady ? (vm.status.hasUpdatesAvailable ? "Apply Updates" : "Re-Apply Patches") : "Patch \(vm.selectedCrossOverName)"))
                        }
                        .padding(.horizontal, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    .disabled(vm.isBusy || !vm.status.crossoverExists)
                }
            }
        }
        .formStyle(.grouped)
    }

    private var optimizationsView: some View {
        Form {
            Section("System & Display") {
                Toggle("macOS Game Mode", isOn: $vm.toggleGameMode)
                    .disabled(vm.isBusy)
                Toggle("MSync + Rosetta 2 AVX", isOn: $vm.enableAVXAndMSync)
                    .disabled(vm.isBusy)
                Toggle("D3DMetal NVIDIA RTX Spoofing", isOn: $vm.toggleNvidiaSpoof)
                    .disabled(vm.isBusy)
                Toggle("DXMT Async Presentation (VSync Off)", isOn: $vm.toggleDXMTAsyncPresent)
                    .disabled(vm.isBusy)
                    .help("Sets DXMT_ASYNC_PRESENT=1 in bottles to opt in to HedgehogWSI's decoupled latest-frame presenter when using a patched DXMT build (no-op on stock DXMT).")
                Toggle("Fullscreen Cursor Lock", isOn: $vm.toggleFullscreenCursorLock)
                    .disabled(vm.isBusy)
                    .help("Sets CaptureDisplaysForFullscreen=Y in existing bottles and new-bottle templates to stop the cursor from flashing in fullscreen games (keeps native Apple cursor; may block Cmd+Tab while fullscreen).")
                Toggle("Apple Metal Performance HUD", isOn: $vm.toggleMetalHUD)
                    .disabled(vm.isBusy)
                Toggle(isOn: $vm.toggleClamshellFix) {
                    HStack(spacing: 6) {
                        Text("Clamshell TV Display Fix")
                        Text("BETA")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(.orange.opacity(0.15), in: Capsule())
                    }
                }
                .disabled(vm.isBusy)
                .help("Injects ClamshellFix.dylib into bottles to guard external TV mode-switching, 0 Hz VRR/HDMI refresh rates, fullscreen display capture, and transient nil screens during lid-close transitions (no-op on the built-in display).")
            }

            Section("FSR 4 Settings") {
                Toggle("FSR 4 Overlay Panel", isOn: $vm.toggleFSR4Panel)
                    .disabled(vm.isBusy || !vm.status.hasFSR4)
                    .help("Launches FSR4 Panel.app alongside games to switch FSR 4 models, sharpness, and diagnostics (requires FSR 4 Support installed).")
                Picker("FSR 4 Model", selection: $vm.fsr4Profile) {
                    ForEach(FSR4Integration.FSR4ModelOption.allCases) { option in
                        Text(option.displayName).tag(option)
                    }
                }
                .disabled(vm.isBusy || !vm.status.hasFSR4)
                .help("Selects FSR4_PROFILE in CrossOver bottles (Full, Lite, or Reduced Grid / Lossy).")
            }
        }
        .formStyle(.grouped)
    }

    private var maintenanceView: some View {
        Form {
            Section("Shader & Registry Caches") {
                LabeledContent("Cached Data") {
                    HStack(spacing: 12) {
                        Text(vm.status.formattedCacheSize)
                            .foregroundStyle(.secondary)
                        Button("Purge...", role: .destructive) {
                            isConfirmingCachePurge = true
                        }
                        .disabled(vm.isBusy)
                    }
                }
            }

            Section {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 3) {
                            if vm.logs.isEmpty {
                                Text("No recent activity.")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(Array(vm.logs.enumerated()), id: \.offset) { idx, line in
                                    Text(line)
                                        .font(.caption.monospaced())
                                        .foregroundStyle(line.contains("[Error]") ? .red : (line.contains("[OK]") ? .green : .primary))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .id(idx)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 220)
                    .onChange(of: vm.logs.count) { _ in
                        if let last = vm.logs.indices.last {
                            proxy.scrollTo(last, anchor: .bottom)
                        }
                    }
                }
            } header: {
                HStack {
                    Text("Console")
                    Spacer()
                    Button("Copy") { vm.copyLogs() }
                        .buttonStyle(.borderless)
                        .disabled(vm.logs.isEmpty)
                    Button("Clear") { vm.clearLogs() }
                        .buttonStyle(.borderless)
                        .disabled(vm.logs.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - App Delegate & Window Setup

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMainMenu()
        let contentView = ContentView()
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 660),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Bottle Utility"
        window.toolbar = NSToolbar()
        window.toolbarStyle = .unified
        window.titlebarSeparatorStyle = .automatic
        window.isMovableByWindowBackground = true
        window.minSize = NSSize(width: 740, height: 640)

        window.contentViewController = NSHostingController(rootView: contentView)
        window.setContentSize(NSSize(width: 800, height: 660))
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Bottle Utility", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        let updateItem = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        updateItem.target = self
        appMenu.addItem(updateItem)
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Bottle Utility", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = NSMenuItem(title: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(hideOthers)
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Bottle Utility", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(redoItem)
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(.separator())
        windowMenu.addItem(withTitle: "Bring All to Front", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)

        NSApp.mainMenu = mainMenu
        NSApp.windowsMenu = windowMenu
    }

    @objc private func checkForUpdates() {
        let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0"
        guard let apiURL = URL(string: "https://api.github.com/repos/passs0/bottle-utility/releases/latest") else { return }
        Task { @MainActor in
            var req = URLRequest(url: apiURL, timeoutInterval: 10)
            req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            req.setValue("Bottle Utility", forHTTPHeaderField: "User-Agent")
            do {
                let (data, _) = try await URLSession.shared.data(for: req)
                struct Rel: Decodable {
                    struct Asset: Decodable { let name: String; let browser_download_url: String }
                    let tag_name: String; let html_url: String; let assets: [Asset]
                }
                let rel = try JSONDecoder().decode(Rel.self, from: data)
                let latest = rel.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
                let a = latest.split(separator: ".").map { Int($0) ?? 0 }
                let b = current.split(separator: ".").map { Int($0) ?? 0 }
                var newer = false
                for i in 0..<max(a.count, b.count) {
                    let av = i < a.count ? a[i] : 0
                    let bv = i < b.count ? b[i] : 0
                    if av != bv { newer = av > bv; break }
                }
                let alert = NSAlert()
                if newer, let url = rel.assets.first(where: { $0.name.hasSuffix(".dmg") }).flatMap({ URL(string: $0.browser_download_url) }) ?? URL(string: rel.html_url) {
                    alert.messageText = "A new version of Bottle Utility is available."
                    alert.informativeText = "Bottle Utility \(latest) is available — you have \(current)."
                    alert.addButton(withTitle: "Download")
                    alert.addButton(withTitle: "Later")
                    if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(url) }
                } else {
                    alert.messageText = "You’re up to date."
                    alert.informativeText = "Bottle Utility \(current) is currently the newest version available."
                    alert.addButton(withTitle: "OK")
                    alert.runModal()
                }
            } catch {
                let alert = NSAlert()
                alert.messageText = "Unable to Check for Updates"
                alert.informativeText = error.localizedDescription
                alert.alertStyle = .warning
                alert.addButton(withTitle: "OK")
                alert.runModal()
            }
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
