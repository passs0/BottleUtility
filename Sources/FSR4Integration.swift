import Foundation

/// Integrates FSR4Mac (`pikandchute/fsr4-native-macos`) into CrossOver and its bottles.
enum FSR4Integration {
    static let repo = "pikandchute/fsr4-native-macos"
    private static let hookName = "libfsr4hook.dylib"
    private static let loadCommandString = "@loader_path/libfsr4hook.dylib"
    private static let loadCommandData = Data(loadCommandString.utf8)
    private static let redirectKey = "D3DMETAL_FRAMEWORK_PATH"
    private static let frameworkKey = "FSR4_FRAMEWORK"

    enum FSR4ModelOption: String, CaseIterable, Identifiable {
        case auto = "auto"
        case full = "exact-fast"
        case lite = "int8-lite"
        case reducedGrid = "lossy2"
        case liteLossy = "int8-lite-lossy"

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .auto: return "Auto (Panel Default)"
            case .full: return "Full (4.1.2 Exact)"
            case .lite: return "Lite (4.1.2 INT8)"
            case .reducedGrid: return "Reduced Grid (Lossy)"
            case .liteLossy: return "Lite Lossy"
            }
        }

        var envValue: String? {
            self == .auto ? nil : rawValue
        }

        static func from(envValue: String?) -> FSR4ModelOption {
            guard let v = envValue?.trimmingCharacters(in: .whitespacesAndNewlines), !v.isEmpty else {
                return .auto
            }
            return FSR4ModelOption(rawValue: v) ?? .auto
        }
    }

    private static let fsr4BottleKeys = [
        "FSR4_ROOT",
        "FSR4_BOTTLE_ASSETS",
        "FSR4_GLOBAL_MODE",
        "FSR4_REPLACE",
        "FSR4_COMPILE",
        "FSR4_HOOK_LOG",
        "FSR4_PANEL",
        "FSR4_PROFILE",
        "FSR4_MODEL",
        "FSR4_FG",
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

    static var anrDirectory: URL {
        installRoot.appendingPathComponent("ANR", isDirectory: true)
    }

    static var hasANRRuntime: Bool {
        let fm = FileManager.default
        return fm.fileExists(atPath: anrDirectory.appendingPathComponent("manifest.json").path) &&
               fm.fileExists(atPath: anrDirectory.appendingPathComponent("kernels.metallib").path)
    }

    static func importANRRuntime(from sourceURL: URL) throws {
        let fm = FileManager.default
        let manifestURL = sourceURL.appendingPathComponent("manifest.json")
        let kernelsURL = sourceURL.appendingPathComponent("kernels.metallib")
        guard fm.fileExists(atPath: manifestURL.path), fm.fileExists(atPath: kernelsURL.path) else {
            throw BottleUtilityError.message("Selected folder is not a valid ANR runtime (missing manifest.json or kernels.metallib).")
        }
        try fm.createDirectory(at: installRoot, withIntermediateDirectories: true)
        if fm.fileExists(atPath: anrDirectory.path) {
            try fm.removeItem(at: anrDirectory)
        }
        try fm.copyItem(at: sourceURL, to: anrDirectory)
    }

    static func installANRRuntime(log: @escaping (String) async -> Void) async throws {
        guard isSupportedMacOS else {
            throw BottleUtilityError.message("ANR Frame Generation requires macOS 26 or newer.")
        }
        let fm = FileManager.default
        let toolSearchPaths = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]
        func findBinary(_ name: String) -> String? {
            for dir in toolSearchPaths {
                let candidate = "\(dir)/\(name)"
                if fm.isExecutableFile(atPath: candidate) { return candidate }
            }
            return nil
        }
        func hasMetalToolchain() -> Bool {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
            p.arguments = ["--find", "metal"]
            p.standardOutput = Pipe()
            p.standardError = Pipe()
            try? p.run()
            p.waitUntilExit()
            return p.terminationStatus == 0
        }

        let stage = fm.temporaryDirectory.appendingPathComponent("BottleUtility-ANR-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: stage, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: stage) }

        if !hasMetalToolchain() {
            guard let ghPath = findBinary("gh") else {
                throw BottleUtilityError.message("No local Xcode Metal Toolchain found. Install GitHub CLI ('brew install gh' + 'gh auth login') so Bottle Utility can fetch your private Actions ANR build.")
            }
            try await installANRFromGitHubActions(ghPath: ghPath, stage: stage, log: log)
            return
        }

        var missingFormulae: [String] = []
        if findBinary("spirv-cross") == nil { missingFormulae.append("spirv-cross") }
        if findBinary("zstd") == nil { missingFormulae.append("zstd") }
        if !missingFormulae.isEmpty {
            guard let brewPath = findBinary("brew") else {
                throw BottleUtilityError.message("ANR build requires Homebrew (\(missingFormulae.joined(separator: ", "))) — install Homebrew first.")
            }
            await log("Installing ANR dependencies via Homebrew (\(missingFormulae.joined(separator: ", ")))...")
            try BottleUtilityViewModel.runTool(brewPath, arguments: ["install"] + missingFormulae)
        }

        let addonURL = URL(string: "https://github.com/apex-compute/ANR/releases/download/FG-V.B20/anr-fg-V.B20-addon.zip")!
        let fsr4RepoURL = URL(string: "https://github.com/pikandchute/fsr4-native-macos/archive/refs/heads/main.tar.gz")!

        await log("Downloading ANR FG-V.B20 addon...")
        let (addonTmp, addonResp) = try await URLSession.shared.download(from: addonURL)
        guard (addonResp as? HTTPURLResponse)?.statusCode == 200 else {
            throw BottleUtilityError.message("Failed to download ANR FG-V.B20 addon.")
        }
        let addonZip = stage.appendingPathComponent("anr-fg-V.B20-addon.zip")
        try fm.moveItem(at: addonTmp, to: addonZip)

        await log("Downloading FSR4Mac ANR shader builder...")
        let (repoTmp, repoResp) = try await URLSession.shared.download(from: fsr4RepoURL)
        guard (repoResp as? HTTPURLResponse)?.statusCode == 200 else {
            throw BottleUtilityError.message("Failed to download FSR4Mac ANR builder.")
        }
        let repoTar = stage.appendingPathComponent("fsr4.tar.gz")
        try fm.moveItem(at: repoTmp, to: repoTar)

        let repoDir = stage.appendingPathComponent("fsr4-src", isDirectory: true)
        try fm.createDirectory(at: repoDir, withIntermediateDirectories: true)
        try BottleUtilityViewModel.runTool("/usr/bin/tar", arguments: ["-xzf", repoTar.path, "--strip-components=1", "-C", repoDir.path])

        let outDir = stage.appendingPathComponent("anr_runtime_v20", isDirectory: true)
        await log("Compiling ANR Metal kernels (this may take ~30s)...")
        let prepareScript = repoDir.appendingPathComponent("tools/anr/prepare.py")
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
        proc.arguments = [prepareScript.path, "--addon", addonZip.path, "--output", outDir.path]
        proc.currentDirectoryURL = repoDir
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = (toolSearchPaths + [env["PATH"] ?? ""]).joined(separator: ":")
        proc.environment = env
        let errPipe = Pipe()
        proc.standardError = errPipe
        proc.standardOutput = Pipe()
        try proc.run()
        proc.waitUntilExit()
        if proc.terminationStatus != 0 {
            let msg = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "ANR build failed."
            throw BottleUtilityError.message(msg.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        try importANRRuntime(from: outDir)
        await log("[OK] ANR Frame Generation runtime installed to \(anrDirectory.path).")
    }

    private static func installANRFromGitHubActions(
        ghPath: String,
        stage: URL,
        log: @escaping (String) async -> Void
    ) async throws {
        let appRepo = "passs0/bottle-utility"
        await log("No local Xcode Metal Toolchain — checking private GitHub Actions ANR artifact...")

        func latestSuccessfulRunID() -> String? {
            guard let res = try? BottleUtilityViewModel.runTool(
                ghPath,
                arguments: ["run", "list", "--repo", appRepo, "--workflow", "build-anr.yml", "--status", "success", "--limit", "1", "--json", "databaseId", "--jq", ".[0].databaseId"]
            ) else { return nil }
            let id = res.output.trimmingCharacters(in: .whitespacesAndNewlines)
            return id.isEmpty || id == "null" ? nil : id
        }

        var runID = latestSuccessfulRunID()
        if runID == nil {
            await log("Triggering build-anr.yml on GitHub Actions (takes ~1-2 min)...")
            _ = try BottleUtilityViewModel.runTool(ghPath, arguments: ["workflow", "run", "build-anr.yml", "--repo", appRepo])
            for _ in 0..<40 {
                try await Task.sleep(nanoseconds: 5_000_000_000)
                if let id = latestSuccessfulRunID() {
                    runID = id
                    break
                }
            }
        }
        guard let finalRunID = runID else {
            throw BottleUtilityError.message("GitHub Actions ANR build did not complete in time. Check 'gh run list --repo \(appRepo) --workflow build-anr.yml'.")
        }

        await log("Downloading ANR runtime artifact (run \(finalRunID))...")
        let dlDir = stage.appendingPathComponent("anr-artifact", isDirectory: true)
        try FileManager.default.createDirectory(at: dlDir, withIntermediateDirectories: true)
        _ = try BottleUtilityViewModel.runTool(
            ghPath,
            arguments: ["run", "download", finalRunID, "--repo", appRepo, "-n", "anr-runtime-v20", "-D", dlDir.path]
        )
        try importANRRuntime(from: dlDir)
        await log("[OK] ANR Frame Generation runtime installed to \(anrDirectory.path).")
    }

    static func removeANRRuntime(bottlesPath: String) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: anrDirectory.path) {
            try fm.removeItem(at: anrDirectory)
        }
        for confURL in BottleUtilityViewModel.bottleConfURLs(in: bottlesPath) {
            try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: "FSR4_FG", value: nil)
        }
    }

    static func currentProfile(in bottlesPath: String) -> FSR4ModelOption {
        for confURL in BottleUtilityViewModel.bottleConfURLs(in: bottlesPath) {
            if let text = try? String(contentsOf: confURL, encoding: .utf8) {
                for option in FSR4ModelOption.allCases where option != .auto {
                    if text.contains("\"FSR4_PROFILE\" = \"\(option.rawValue)\"") {
                        return option
                    }
                }
            }
        }
        return .auto
    }

    static func isANREnabled(in bottlesPath: String) -> Bool {
        for confURL in BottleUtilityViewModel.bottleConfURLs(in: bottlesPath) {
            if let text = try? String(contentsOf: confURL, encoding: .utf8),
               text.contains("\"FSR4_FG\" = \"anr\"") {
                return true
            }
        }
        return false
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

    /// Injects `LC_LOAD_DYLIB @loader_path/libfsr4hook.dylib` into a staged `D3DMetal` Mach-O binary (thin or universal) and ad-hoc signs it.
    static func patchD3DMetalBinary(at binaryURL: URL) throws {
        var bytes = try Data(contentsOf: binaryURL)
        let invalid = BottleUtilityError.message("Unsupported D3DMetal Mach-O layout. No changes made.")

        func readUInt32LE(_ offset: Int) throws -> Int {
            guard offset >= 0, offset + 4 <= bytes.count else { throw invalid }
            return bytes.withUnsafeBytes { Int($0.loadUnaligned(fromByteOffset: offset, as: UInt32.self)) }
        }

        func readUInt32BE(_ offset: Int) throws -> UInt32 {
            guard offset >= 0, offset + 4 <= bytes.count else { throw invalid }
            return bytes.withUnsafeBytes { UInt32(bigEndian: $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self)) }
        }

        func readUInt64BE(_ offset: Int) throws -> UInt64 {
            guard offset >= 0, offset + 8 <= bytes.count else { throw invalid }
            return bytes.withUnsafeBytes { UInt64(bigEndian: $0.loadUnaligned(fromByteOffset: offset, as: UInt64.self)) }
        }

        func patchSlice(base: Int, sliceSize: Int, required: Bool) throws {
            let sliceEnd = base + sliceSize
            guard base >= 0, sliceEnd <= bytes.count, sliceSize >= 32 else { throw invalid }

            let magic = try readUInt32LE(base)
            let cpuType = try readUInt32LE(base + 4)
            guard magic == 0xfeedfacf, cpuType == 0x01000007 || cpuType == 0x0100000c else {
                if required { throw invalid }
                return
            }

            let sliceData = bytes[base..<sliceEnd]
            if sliceData.range(of: loadCommandData) != nil {
                return
            }

            let count = try readUInt32LE(base + 16)
            let size = try readUInt32LE(base + 20)
            let headerEnd = base + 32 + size
            var cursor = base + 32
            var textFileOffset = 0

            for _ in 0..<count {
                let cmd = try readUInt32LE(cursor)
                let length = try readUInt32LE(cursor + 4)
                guard length >= 8, cursor + length <= headerEnd, headerEnd <= sliceEnd else { throw invalid }
                if cmd == 0x19 { // LC_SEGMENT_64
                    let sectionCount = try readUInt32LE(cursor + 64)
                    guard 72 + 80 * sectionCount <= length else { throw invalid }
                    for index in 0..<sectionCount {
                        let section = cursor + 72 + index * 80
                        if bytes[section..<(section + 7)].elementsEqual("__text\0".utf8) {
                            textFileOffset = try readUInt32LE(section + 48)
                        }
                    }
                }
                cursor += length
            }

            let commandLength = (24 + loadCommandData.count + 8) & ~7
            let textOffset = base + textFileOffset
            guard cursor == headerEnd,
                  textFileOffset > 0,
                  textOffset <= sliceEnd else {
                throw invalid
            }

            guard headerEnd + commandLength <= textOffset,
                  bytes[headerEnd..<(headerEnd + commandLength)].allSatisfy({ $0 == 0 }) else {
                if required { throw invalid }
                return
            }

            func putLE(_ offset: Int, _ value: Int) {
                withUnsafeBytes(of: UInt32(value).littleEndian) {
                    bytes.replaceSubrange(offset..<(offset + 4), with: $0)
                }
            }

            putLE(base + 16, count + 1)
            putLE(base + 20, size + commandLength)
            for (index, value) in [12, commandLength, 24, 0, 65536, 65536].enumerated() {
                putLE(headerEnd + index * 4, value)
            }
            bytes.replaceSubrange((headerEnd + 24)..<(headerEnd + 24 + loadCommandData.count), with: loadCommandData)
        }

        let topMagicBE = try readUInt32BE(0)
        if topMagicBE == 0xcafebabe || topMagicBE == 0xcafebabf {
            let is64 = (topMagicBE == 0xcafebabf)
            let archCount = Int(try readUInt32BE(4))
            let archStride = is64 ? 32 : 20
            var patchedX86 = false

            for index in 0..<archCount {
                let entry = 8 + index * archStride
                let cpu = Int(try readUInt32BE(entry))
                let sliceOffset = is64 ? Int(try readUInt64BE(entry + 8)) : Int(try readUInt32BE(entry + 8))
                let sliceSize = is64 ? Int(try readUInt64BE(entry + 16)) : Int(try readUInt32BE(entry + 12))
                let isX86 = (cpu == 0x01000007)
                try patchSlice(base: sliceOffset, sliceSize: sliceSize, required: isX86)
                if isX86 { patchedX86 = true }
            }

            guard patchedX86 else { throw invalid }
        } else {
            try patchSlice(base: 0, sliceSize: bytes.count, required: true)
        }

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
        profile: FSR4ModelOption = .auto,
        enableANR: Bool = false,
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
        if let profileVal = profile.envValue {
            bottleSettings["FSR4_PROFILE"] = profileVal
        }
        if enableANR && hasANRRuntime {
            bottleSettings["FSR4_FG"] = "anr"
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
            if profile == .auto {
                try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: "FSR4_PROFILE", value: nil)
            }
            if !(enableANR && hasANRRuntime) {
                try BottleUtilityViewModel.updateBottleEnvVar(at: confURL, key: "FSR4_FG", value: nil)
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
