import Foundation

/// Integrates FSR4Mac (`pikandchute/fsr4-native-macos`) into CrossOver and its bottles.
enum FSR4Integration {
    static let repo = "pikandchute/fsr4-native-macos"
    private static let hookName = "libfsr4hook.dylib"
    private static let loadCommandString = "@loader_path/libfsr4hook.dylib"
    private static let loadCommandData = Data(loadCommandString.utf8)
    private static let redirectKey = "D3DMETAL_FRAMEWORK_PATH"
    private static let frameworkKey = "FSR4_FRAMEWORK"

    private static let fsr4BottleKeys = [
        "FSR4_ROOT",
        "FSR4_BOTTLE_ASSETS",
        "FSR4_GLOBAL_MODE",
        "FSR4_REPLACE",
        "FSR4_COMPILE",
        "FSR4_HOOK_LOG",
        "FSR4_PANEL",
        "FSR4_FRAMEWORK",
        "D3DMETAL_FRAMEWORK_PATH"
    ]

    static var installRoot: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/fsr4-native-macos", isDirectory: true)
    }

    static var distDirectory: URL {
        installRoot.appendingPathComponent("dist/crossover", isDirectory: true)
    }

    static var assetsDirectory: URL {
        installRoot.appendingPathComponent("BottleRuntime", isDirectory: true)
    }

    static var versionMarkerURL: URL {
        installRoot.appendingPathComponent(".bottleutility_version")
    }

    static var isSupportedMacOS: Bool {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26
    }

    static func d3dMetalBinaryURL(in cxAppPath: String, gptkSubdir: String) -> URL {
        URL(fileURLWithPath: cxAppPath)
            .appendingPathComponent("Contents/SharedSupport/CrossOver/\(gptkSubdir)/external/D3DMetal.framework/Versions/A/D3DMetal")
    }

    static func isRedirectMode(cxAppPath: String, gptkSubdir: String) -> Bool {
        let sharedURL = URL(fileURLWithPath: cxAppPath)
            .appendingPathComponent("Contents/SharedSupport/CrossOver/\(gptkSubdir)/external/libd3dshared.dylib")
        guard let data = try? Data(contentsOf: sharedURL) else { return false }
        return data.range(of: Data(redirectKey.utf8)) != nil
    }

    static func isInstalled(cxAppPath: String, gptkSubdir: String) -> Bool {
        let fm = FileManager.default
        let inPlaceBin = d3dMetalBinaryURL(in: cxAppPath, gptkSubdir: gptkSubdir)
        if let data = try? Data(contentsOf: inPlaceBin), data.range(of: loadCommandData) != nil {
            return true
        }
        let redirectBin = distDirectory.appendingPathComponent("D3DMetal.framework/Versions/A/D3DMetal")
        if isRedirectMode(cxAppPath: cxAppPath, gptkSubdir: gptkSubdir),
           fm.fileExists(atPath: redirectBin.path),
           let data = try? Data(contentsOf: redirectBin),
           data.range(of: loadCommandData) != nil {
            return true
        }
        return false
    }

    static func installedVersionTag() -> String {
        if let marker = try? String(contentsOf: versionMarkerURL, encoding: .utf8)
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !marker.isEmpty {
            return normalizeReleaseTag(marker)
        }
        return ""
    }

    static func normalizeReleaseTag(_ tag: String) -> String {
        let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("crossover-") {
            return String(trimmed.dropFirst("crossover-".count))
        }
        return trimmed
    }

    static func isPanelEnabled(in bottlesPath: String) -> Bool {
        for confURL in BottleUtilityViewModel.bottleConfURLs(in: bottlesPath) {
            if let text = try? String(contentsOf: confURL, encoding: .utf8),
               text.contains("\"FSR4_PANEL\"") {
                return true
            }
        }
        return false
    }

    /// Injects `LC_LOAD_DYLIB @loader_path/libfsr4hook.dylib` into a staged `D3DMetal` Mach-O binary and ad-hoc signs it.
    static func patchD3DMetalBinary(at binaryURL: URL) throws {
        var bytes = try Data(contentsOf: binaryURL)
        let invalid = BottleUtilityError.message("Unsupported D3DMetal Mach-O layout. No changes made.")

        func word(_ offset: Int) throws -> Int {
            guard offset >= 0, offset + 4 <= bytes.count else { throw invalid }
            return bytes.withUnsafeBytes { Int($0.loadUnaligned(fromByteOffset: offset, as: UInt32.self)) }
        }

        // MH_MAGIC_64 (0xfeedfacf), CPU_TYPE_X86_64 (0x01000007)
        guard try word(0) == 0xfeedfacf, try word(4) == 0x01000007 else {
            throw invalid
        }
        if bytes.range(of: loadCommandData) != nil {
            return
        }

        let count = try word(16)
        let size = try word(20)
        let end = 32 + size
        var cursor = 32
        var textOffset = 0

        for _ in 0..<count {
            let cmd = try word(cursor)
            let length = try word(cursor + 4)
            guard length >= 8, cursor + length <= end, end <= bytes.count else { throw invalid }
            if cmd == 0x19 { // LC_SEGMENT_64
                let sectionCount = try word(cursor + 64)
                guard 72 + 80 * sectionCount <= length else { throw invalid }
                for index in 0..<sectionCount {
                    let section = cursor + 72 + index * 80
                    if bytes[section..<(section + 7)].elementsEqual("__text\0".utf8) {
                        textOffset = try word(section + 48)
                    }
                }
            }
            cursor += length
        }

        let commandLength = (24 + loadCommandData.count + 8) & ~7
        guard cursor == end,
              end + commandLength <= textOffset,
              textOffset <= bytes.count,
              bytes[end..<(end + commandLength)].allSatisfy({ $0 == 0 }) else {
            throw invalid
        }

        func put(_ offset: Int, _ value: Int) {
            withUnsafeBytes(of: UInt32(value).littleEndian) {
                bytes.replaceSubrange(offset..<(offset + 4), with: $0)
            }
        }

        put(16, count + 1)
        put(20, size + commandLength)
        for (index, value) in [12, commandLength, 24, 0, 65536, 65536].enumerated() {
            put(end + index * 4, value)
        }
        bytes.replaceSubrange((end + 24)..<(end + 24 + loadCommandData.count), with: loadCommandData)

        try bytes.write(to: binaryURL)
        try BottleUtilityViewModel.runTool(
            "/usr/bin/codesign",
            arguments: ["--force", "--sign", "-", "--timestamp=none", binaryURL.path]
        )
    }

    static func install(
        fromExtractedRoot extractDir: URL,
        versionTag: String,
        cxAppPath: String,
        gptkSubdir: String,
        bottlesPath: String,
        enablePanel: Bool,
        log: @escaping (String) async -> Void
    ) async throws {
        let fm = FileManager.default
        guard let appURL = BottleUtilityViewModel.findDirectory(named: "FSR4Mac.app", in: extractDir, maxDepth: 2) else {
            throw BottleUtilityError.message("Could not locate FSR4Mac.app inside the FSR4Mac release archive.")
        }

        let resources = appURL.appendingPathComponent("Contents/Resources", isDirectory: true)
        let tools = resources.appendingPathComponent("CrossOver", isDirectory: true)
        let runtime = resources.appendingPathComponent("NativeRuntime", isDirectory: true)
        let hookSource = runtime.appendingPathComponent(hookName).resolvingSymlinksInPath()
        let panelSource = tools.appendingPathComponent("FSR4 Panel.app", isDirectory: true)
        let dlopenTest = tools.appendingPathComponent("dlopen_test")

        guard fm.fileExists(atPath: hookSource.path),
              fm.fileExists(atPath: panelSource.path),
              fm.fileExists(atPath: runtime.appendingPathComponent("build/runtime-msl-v1").path) else {
            throw BottleUtilityError.message("Incomplete FSR4Mac payload: missing NativeRuntime or FSR4 Panel.app.")
        }

        let frameworkURL = URL(fileURLWithPath: cxAppPath)
            .appendingPathComponent("Contents/SharedSupport/CrossOver/\(gptkSubdir)/external/D3DMetal.framework", isDirectory: true)
        let binaryURL = frameworkURL.appendingPathComponent("Versions/A/D3DMetal")
        guard fm.fileExists(atPath: binaryURL.path) else {
            throw BottleUtilityError.message("D3DMetal.framework not found in \(cxAppPath).")
        }

        let redirect = isRedirectMode(cxAppPath: cxAppPath, gptkSubdir: gptkSubdir)
        let backupURL = binaryURL.appendingPathExtension("fsr4-original")
        let alreadyPatched = (try? Data(contentsOf: binaryURL))?.range(of: loadCommandData) != nil
        if alreadyPatched && !fm.fileExists(atPath: backupURL.path) {
            throw BottleUtilityError.message("D3DMetal is already patched by FSR4, but D3DMetal.fsr4-original backup is missing.")
        }

        // Stage D3DMetal.framework copy and patch it before touching CrossOver.app
        let stage = fm.temporaryDirectory.appendingPathComponent("BottleUtility-FSR4-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: stage, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: stage) }

        let stagedFramework = stage.appendingPathComponent("D3DMetal.framework", isDirectory: true)
        try fm.copyItem(at: frameworkURL, to: stagedFramework)
        let stagedBinary = stagedFramework.appendingPathComponent("Versions/A/D3DMetal")
        let stagedHook = stagedBinary.deletingLastPathComponent().appendingPathComponent(hookName)
        let stagedBackup = stagedBinary.appendingPathExtension("fsr4-original")
        for url in [stagedBinary, stagedHook, stagedBackup] where fm.fileExists(atPath: url.path) {
            try fm.removeItem(at: url)
        }

        let sourceBinary = alreadyPatched ? backupURL : binaryURL
        try fm.copyItem(at: sourceBinary, to: stagedBinary)
        try fm.copyItem(at: hookSource, to: stagedHook)
        try patchD3DMetalBinary(at: stagedBinary)

        for file in [stagedBinary, stagedHook] {
            try BottleUtilityViewModel.runTool("/usr/bin/codesign", arguments: ["--verify", "--strict", "--all-architectures", file.path])
        }

        if fm.fileExists(atPath: dlopenTest.path), canRunIntelProbe() {
            await log("Running Rosetta Intel loader verification (dlopen_test)...")
            try BottleUtilityViewModel.runTool(dlopenTest.path, arguments: [stagedBinary.path, "--require-hook"])
        }

        // Install runtime assets & panel into ~/Library/Application Support/fsr4-native-macos
        try fm.createDirectory(at: distDirectory, withIntermediateDirectories: true)
        let stagedAssets = stage.appendingPathComponent("BottleRuntime", isDirectory: true)
        try fm.createDirectory(at: stagedAssets, withIntermediateDirectories: true)
        for folder in ["build", "src", "third_party"] {
            try fm.copyItem(
                at: runtime.appendingPathComponent(folder, isDirectory: true),
                to: stagedAssets.appendingPathComponent(folder, isDirectory: true)
            )
        }
        try? fm.removeItem(at: assetsDirectory)
        try fm.moveItem(at: stagedAssets, to: assetsDirectory)

        let installedPanel = distDirectory.appendingPathComponent("FSR4 Panel.app", isDirectory: true)
        try? fm.removeItem(at: installedPanel)
        try fm.copyItem(at: panelSource, to: installedPanel)

        var bottleSettings: [String: String] = [
            "FSR4_ROOT": installRoot.path,
            "FSR4_BOTTLE_ASSETS": assetsDirectory.path,
            "FSR4_GLOBAL_MODE": "1",
            "FSR4_REPLACE": "1",
            "FSR4_COMPILE": "0",
            "FSR4_HOOK_LOG": distDirectory.appendingPathComponent("hook.log").path,
            "D3DM_ENABLE_METALFX": "1"
        ]
        if enablePanel {
            bottleSettings["FSR4_PANEL"] = "1"
        }

        if redirect {
            await log("Installing FSR4Mac hook in redirect mode (CrossOver 24/25)...")
            let redirectFramework = distDirectory.appendingPathComponent("D3DMetal.framework", isDirectory: true)
            try? fm.removeItem(at: redirectFramework)
            try fm.moveItem(at: stagedFramework, to: redirectFramework)
            bottleSettings[redirectKey] = redirectFramework.appendingPathComponent("Versions/A/D3DMetal").path
        } else {
            await log("Installing FSR4Mac hook in-place into D3DMetal.framework...")
            let targetDir = binaryURL.deletingLastPathComponent()
            let targetHook = targetDir.appendingPathComponent(hookName)
            if !alreadyPatched {
                try? fm.removeItem(at: backupURL)
                try fm.copyItem(at: binaryURL, to: backupURL)
            }
            try? fm.removeItem(at: targetHook)
            try fm.copyItem(at: stagedHook, to: targetHook)
            try? fm.removeItem(at: binaryURL)
            try fm.copyItem(at: stagedBinary, to: binaryURL)
            bottleSettings[frameworkKey] = binaryURL.path
        }

        let confURLs = BottleUtilityViewModel.bottleConfURLs(in: bottlesPath)
        for confURL in confURLs {
            for (key, value) in bottleSettings {
                try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: key, value: value)
            }
            if !enablePanel {
                try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: "FSR4_PANEL", value: nil)
            }
        }
        try updateBottlesRegistry(adding: confURLs)
        try normalizeReleaseTag(versionTag).write(to: versionMarkerURL, atomically: true, encoding: .utf8)
    }

    static func restore(
        cxAppPath: String,
        gptkSubdir: String,
        bottlesPath: String,
        log: @escaping (String) async -> Void
    ) async throws {
        let fm = FileManager.default
        let binaryURL = d3dMetalBinaryURL(in: cxAppPath, gptkSubdir: gptkSubdir)
        let backupURL = binaryURL.appendingPathExtension("fsr4-original")
        let hookURL = binaryURL.deletingLastPathComponent().appendingPathComponent(hookName)

        if fm.fileExists(atPath: backupURL.path) {
            await log("Restoring D3DMetal.fsr4-original in \(URL(fileURLWithPath: cxAppPath).lastPathComponent)...")
            try? fm.removeItem(at: binaryURL)
            try fm.moveItem(at: backupURL, to: binaryURL)
        }
        if fm.fileExists(atPath: hookURL.path) {
            try? fm.removeItem(at: hookURL)
        }

        let redirectFramework = distDirectory.appendingPathComponent("D3DMetal.framework", isDirectory: true)
        if fm.fileExists(atPath: redirectFramework.path) {
            try? fm.removeItem(at: redirectFramework)
        }

        let confURLs = BottleUtilityViewModel.bottleConfURLs(in: bottlesPath)
        for confURL in confURLs {
            for key in fsr4BottleKeys {
                try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: key, value: nil)
            }
        }
        try updateBottlesRegistry(removing: confURLs)
        try? fm.removeItem(at: versionMarkerURL)
    }

    /// Cleans up FSR4 hook markers/registry before replacing D3DMetal via GPTK .dmg or Restore Original.
    static func cleanupBeforeGPTKSwap(cxAppPath: String, gptkSubdir: String, bottlesPath: String) {
        let fm = FileManager.default
        let binaryURL = d3dMetalBinaryURL(in: cxAppPath, gptkSubdir: gptkSubdir)
        let backupURL = binaryURL.appendingPathExtension("fsr4-original")
        let hookURL = binaryURL.deletingLastPathComponent().appendingPathComponent(hookName)
        try? fm.removeItem(at: backupURL)
        try? fm.removeItem(at: hookURL)
        let confURLs = BottleUtilityViewModel.bottleConfURLs(in: bottlesPath)
        for confURL in confURLs {
            for key in fsr4BottleKeys {
                try? BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: key, value: nil)
            }
        }
        try? updateBottlesRegistry(removing: confURLs)
        try? fm.removeItem(at: versionMarkerURL)
    }

    private static func updateBottlesRegistry(adding: [URL] = [], removing: [URL] = []) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: distDirectory, withIntermediateDirectories: true)
        let registryURL = distDirectory.appendingPathComponent("bottles.json")
        var paths = Set<String>()
        if let data = try? Data(contentsOf: registryURL),
           let decoded = try? JSONDecoder().decode([String].self, from: data) {
            paths.formUnion(decoded)
        }
        for url in removing {
            paths.remove(url.resolvingSymlinksInPath().path)
        }
        for url in adding {
            paths.insert(url.resolvingSymlinksInPath().path)
        }
        let encoded = try JSONEncoder().encode(paths.sorted())
        try encoded.write(to: registryURL, options: .atomic)
    }

    private static func canRunIntelProbe() -> Bool {
        var ret: Int32 = 0
        var size = MemoryLayout<Int32>.size
        if sysctlbyname("sysctl.proc_translated", &ret, &size, nil, 0) == 0 {
            return true
        }
        return FileManager.default.fileExists(atPath: "/Library/Apple/usr/libexec/oah/libRosettaRuntime")
    }
}
