#!/usr/bin/env -S swift -module-cache-path /tmp/clang-module-cache
//
// Silent Hill 2 Remake - Save Cheat & Item Injector CLI
// A clean, modular offline save modifier to inspect, toggle cheats, and inject any
// memo, glimpse of the past, ending item, weapon, or arbitrary game item.
// Includes Progression Protection Guard to prevent level streaming crashes.
//
// ⚠️  DISCLAIMER & STABILITY WARNING:
// Unreal Engine 5 uses asynchronous level streaming. If a save contains key items,
// zone-specific memos, or puzzle objects belonging to areas that have not been loaded
// or streamed into memory yet (e.g. Prison or Lakeview Hotel items in Brookhaven Hospital),
// the game engine will dereference null pointers (EXCEPTION_ACCESS_VIOLATION 0x142ac006e)
// and crash immediately upon loading the save file!
//
// The built-in Progression Guard is enabled by default to automatically filter all
// injections to safe limits matching your save's current progression tier.
// Injecting items ahead of your story progress with --no-guard WILL cause game crashes!

import Foundation
import zlib

// MARK: - Data helpers

extension Data {
    func firstRange(of pattern: Data, in range: Range<Int>? = nil) -> Range<Int>? {
        let searchRange = range ?? (0..<count)
        guard !pattern.isEmpty, searchRange.count >= pattern.count else { return nil }
        return self.range(of: pattern, options: [], in: searchRange)
    }

    func readUInt32LE(at offset: Int) -> UInt32 {
        precondition(offset + 4 <= count)
        return UInt32(self[offset])
            | (UInt32(self[offset + 1]) << 8)
            | (UInt32(self[offset + 2]) << 16)
            | (UInt32(self[offset + 3]) << 24)
    }

    func readUInt64LE(at offset: Int) -> UInt64 {
        precondition(offset + 8 <= count)
        var value: UInt64 = 0
        for i in 0..<8 {
            value |= UInt64(self[offset + i]) << (8 * i)
        }
        return value
    }

    func readFloatLE(at offset: Int) -> Float {
        Float(bitPattern: readUInt32LE(at: offset))
    }

    mutating func writeUInt32LE(_ value: UInt32, at offset: Int) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { bytes in
            replaceSubrange(offset..<(offset + 4), with: bytes)
        }
    }

    mutating func writeUInt64LE(_ value: UInt64, at offset: Int) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { bytes in
            replaceSubrange(offset..<(offset + 8), with: bytes)
        }
    }

    mutating func writeFloatLE(_ value: Float, at offset: Int) {
        writeUInt32LE(value.bitPattern, at: offset)
    }

    static func uint32LE(_ value: UInt32) -> Data {
        var le = value.littleEndian
        return Data(bytes: &le, count: 4)
    }

    static func uint64LE(_ value: UInt64) -> Data {
        var le = value.littleEndian
        return Data(bytes: &le, count: 8)
    }

    init?(hexString: String) {
        let cleaned = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count % 2 == 0 else { return nil }
        var bytes = [UInt8]()
        bytes.reserveCapacity(cleaned.count / 2)
        var idx = cleaned.startIndex
        while idx < cleaned.endIndex {
            let nextIdx = cleaned.index(idx, offsetBy: 2)
            guard let byte = UInt8(cleaned[idx..<nextIdx], radix: 16) else { return nil }
            bytes.append(byte)
            idx = nextIdx
        }
        self.init(bytes)
    }

    var hexString: String {
        map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Save directory discovery

func findSaveDir() -> String {
    let fm = FileManager.default
    let env = ProcessInfo.processInfo.environment
    if let custom = env["SH2_SAVE_DIR"], !custom.isEmpty {
        var isDir: ObjCBool = false
        if fm.fileExists(atPath: custom, isDirectory: &isDir), isDir.boolValue {
            return custom
        }
    }

    let home = fm.homeDirectoryForCurrentUser.path
    let bottlesRoot = "\(home)/Library/Application Support/CrossOver/Bottles"
    var matches: [(path: String, mtime: Date)] = []

    if let bottles = try? fm.contentsOfDirectory(atPath: bottlesRoot) {
        for bottle in bottles {
            let usersRoot = "\(bottlesRoot)/\(bottle)/drive_c/users"
            guard let users = try? fm.contentsOfDirectory(atPath: usersRoot) else { continue }
            for user in users {
                let savedDir = "\(usersRoot)/\(user)/AppData/Local/SilentHill2/Saved"
                guard let entries = try? fm.contentsOfDirectory(atPath: savedDir) else { continue }
                for entry in entries where entry.hasPrefix("SaveGames") {
                    let full = "\(savedDir)/\(entry)"
                    var isDir: ObjCBool = false
                    if fm.fileExists(atPath: full, isDirectory: &isDir), isDir.boolValue {
                        let attrs = try? fm.attributesOfItem(atPath: full)
                        let mtime = (attrs?[.modificationDate] as? Date) ?? .distantPast
                        matches.append((full, mtime))
                    }
                }
            }
        }
    }

    if let newest = matches.max(by: { $0.mtime < $1.mtime }) {
        return newest.path
    }

    if let localAppData = env["LOCALAPPDATA"], !localAppData.isEmpty {
        let winPath = "\(localAppData)/SilentHill2/Saved/SaveGames"
        var isDir: ObjCBool = false
        if fm.fileExists(atPath: winPath, isDirectory: &isDir), isDir.boolValue {
            return winPath
        }
    }

    return "\(home)/Library/Application Support/CrossOver/Bottles/GOG Galaxy/drive_c/users/crossover/AppData/Local/SilentHill2/Saved/SaveGames"
}

let defaultSaveDir = findSaveDir()

// MARK: - Constants & Catalogs

let propertyHeader = Data("Quantity\0".utf8)
    + Data([0x0c, 0x00, 0x00, 0x00])
    + Data("IntProperty\0".utf8)
    + Data([0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00])

let healthHeader = Data("HealthValue\0".utf8)
    + Data([0x0e, 0x00, 0x00, 0x00])
    + Data("FloatProperty\0".utf8)
    + Data([0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00])

let allGlimpses: [(guid: String, name: String)] = [
    ("cb79a1a402597b48bf9f447532e175d0", "Glimpse #01 - Observation Deck Path"),
    ("2e3b6ffad031c34fa9e28022b74b5881", "Glimpse #02 - Silent Hill Entrance Trail"),
    ("876ee3c6fa5df1438786be750c84fce9", "Glimpse #03 - East South Vale Cemetery"),
    ("9dbcf3152db409419645721c0c487e21", "Glimpse #04 - Martin Street Alleyway"),
    ("348b1421262ee145bfbc51c834e41084", "Glimpse #05 - Katz Street Roadblock"),
    ("5d673b2f089c594393ecb1d3899c57a1", "Glimpse #06 - Wood Side Apartments Garbage Chute"),
    ("68e1b0e451972e4798e5e376ade911e2", "Glimpse #07 - Wood Side Apartments Room 213"),
    ("32d003c840c4714f8e240dce2ad6fceb", "Glimpse #08 - Blue Creek Apartments Clock Room"),
    ("cb4be69d9800734cbcb8e631c7c035e4", "Glimpse #09 - Blue Creek Apartments Room 109"),
    ("6f8ce80c6e7a3d41bb3c4bae4e48a7f2", "Glimpse #10 - Rosewater Park Pier"),
    ("676e1484b75c6747a4da3ab3a8fadc9e", "Glimpse #11 - Rosewater Park Statue"),
    ("434572a42998414abf12f80462e63067", "Glimpse #12 - Brookhaven Hospital Entrance"),
    ("51dccdbd4cacf248be354791ac5804b7", "Glimpse #13 - Brookhaven Hospital Examination Room"),
    ("e1853cd42ccf7340bba56f19b2522635", "Glimpse #14 - Brookhaven Hospital Basement"),
    ("e9aca85caf4518419b32068d14e5b00c", "Glimpse #15 - Brookhaven Hospital Otherworld Rooftop"),
    ("e9e189e223625947b728a10c5b0d76ce", "Glimpse #16 - West South Vale Historical Society Gate"),
    ("1fb122ed91a05544ba03e6d07dddcf08", "Glimpse #17 - Silent Hill Historical Society Gallery"),
    ("72902cd28bd2a94a982fb30dac10428b", "Glimpse #18 - Toluca Prison Shower Room"),
    ("dcac4e89d8e89d4f96ff1143c425a0c9", "Glimpse #19 - Toluca Prison Execution Yard"),
    ("28a9d98e12ed534a9f2dad930032a6b3", "Glimpse #20 - Labyrinth Despair Hallway"),
    ("f22c569015175243a78acaeab547c6a2", "Glimpse #21 - Labyrinth Rotten Area Room"),
    ("a985c7907a3f7d47a64fea1cea53ba29", "Glimpse #22 - Toluca Lake Dock Pier"),
    ("186e97749af94a4189a15e347187e045", "Glimpse #23 - Lakeview Hotel Pier Boat"),
    ("45400dbd15b0b840914b82ad9bd25049", "Glimpse #24 - Lakeview Hotel Garden"),
    ("688d251f1fcb7546905d79c4e430324b", "Glimpse #25 - Lakeview Hotel Reading Room"),
    ("cb7cf6d325ee794f8c27bdb6a7291e78", "Glimpse #26 - Lakeview Hotel Employee Stairwell"),
]

let allMemos: [String] = [
    "EcFW_BackRoomNote",
    "EcFW_BigJaysNote",
    "EcFW_Blockage_Note",
    "EcFW_CamperNote_Hard",
    "EcFW_FlowerShopNote",
    "EcFW_GrandMarketCodeNote",
    "EcFW_GroovyMusicNote",
    "EcFW_MartinStBody_Note",
    "EcFW_Matchbox",
    "EcFW_MotorHomeNote",
    "EcFW_NeelysBarNote",
    "EcFW_OldMap",
    "EcFW_SandersStBody_Note",
    "EcFW_SaulApt_Lobby_Note",
    "EcFW_SaulStBody_Note1",
    "EcFW_SaulStBody_Note2",
    "EcFW_SaulStBody_Note3",
    "EcFW_TenantsNote",
    "EcFW_TexansFlyer",
    "EcOW_LetterTrailer",
    "EcOW_LetterWrench",
    "End_Bliss_Bowling_Note",
    "End_Bliss_Nathan_Note_FirstGame",
    "End_Bliss_Nathan_Note_NG+",
    "HosFW_CodeLocation_Note",
    "HosFW_HeadNursesNote_Hard",
    "HosFW_HospitalSafeNote",
    "HosFW_KeyLockerNote",
    "HosFW_PatientFile1_Note",
    "HosFW_PatientFile2_Note",
    "HosFW_PatientFile3_Note",
    "HosFW_PatientNo22Note",
    "HosFW_PatientNo30Note",
    "HosFW_PatientNo48Note",
    "HosFW_RooftopDiaryPageNote",
    "HosFW_SecurityGuardNoteHard",
    "HosFW_Xray_Note",
    "HosOW_Director_Note1",
    "HosOW_Director_Note2",
    "HosOW_Director_Note3",
    "HosOW_Director_Note4",
    "HosOW_Electroshock_Note1",
    "HosOW_Electroshock_Note2",
    "HosOW_Evaluation_Note",
    "HosOW_Lobotomy_Note",
    "LhFW_CleanUp_Note",
    "LhOW_CleanGardenNote",
    "LhOW_CleanHotelRoomNote",
    "LhOW_CleanUpNote",
    "LhOW_LaurasLetter",
    "LhOW_LostMemories_Note",
    "LhOW_ManagerOfficeKeypadNote",
    "LhOW_Polariod_01_Hard",
    "LhOW_Polaroid_02_Hard",
    "LhOW_Polaroid_03_Hard",
    "LhOW_RecepcionistMemo",
    "PriOW_Boar_Disease_Note3",
    "PriOW_Boar_Prisoner_On_Guards_Note",
    "PriOW_Dove_Kidnapper_Note",
    "PriOW_Ox_Assaulter_Bathroom_Note",
    "PriOW_Ox_Assaulter_Cell_Note",
    "PriOW_Ox_Guards_Noticing_Stalker",
    "PriOW_Ox_Isolation_Cell_Note",
    "PriOW_Photo_Murderer",
    "PriOW_Rifle_Hint",
    "WcFW_Code_Note_Hard",
    "WcFW_Reception_Note",
    "WsaFW_Gun_Note",
    "WsaFW_Surface_Note1",
    "WsaFW_Surface_Note2",
]

let endingItems: [(category: String, items: [(id: String, label: String)])] = [
    ("Rebirth Ending (NG+)", [
        ("End_Reb_CrimsonCeremony", "Crimson Ceremony Book"),
        ("End_Reb_WhiteChrism", "White Chrism"),
        ("End_Reb_ObsidianGoblet", "Obsidian Goblet"),
        ("LhOW_LostMemories_Note", "Book of Lost Memories"),
    ]),
    ("Dog Ending (NG+)", [
        ("End_Dog_Key_Full", "Dog Key"),
    ]),
    ("UFO Ending (NG+)", [
        ("End_UFO_ChannelingStone", "Blue Gem (Channeling Stone)"),
    ]),
    ("Bliss / Stillness / Others", [
        ("End_Silence_KeyofSorrow", "Key of Sorrow"),
        ("End_Silence_Postcard", "Postcard"),
        ("End_Bliss_RustedKey", "Rusted Key"),
    ]),
]

let allStrangePhotos: [String] = (1...26).map { "Reflections_Photo_\($0)" }

// MARK: - Progression helpers

func getSaveLocation(_ rawData: Data) -> String {
    let marker = Data("YDBx".utf8)
    guard let ydbx = rawData.firstRange(of: marker) else { return "Unknown" }
    let header = rawData.subdata(in: 0..<ydbx.lowerBound)
    let ignore: Set<String> = ["Script", "SHProto", "SHSaveGame", "SavePoint", "Autosave", "VASb", "VASbp", "VASbw", "VASby", "VASbz"]

    var current = [UInt8]()
    for byte in header {
        let isWord = (byte >= 65 && byte <= 90) || (byte >= 97 && byte <= 122) || (byte >= 48 && byte <= 57) || byte == 95
        if isWord {
            current.append(byte)
        } else {
            if current.count >= 5, let s = String(bytes: current, encoding: .utf8), !ignore.contains(s), !s.hasPrefix("VASb") {
                return s
            }
            current.removeAll(keepingCapacity: true)
        }
    }
    if current.count >= 5, let s = String(bytes: current, encoding: .utf8), !ignore.contains(s), !s.hasPrefix("VASb") {
        return s
    }
    return "Unknown"
}

func getProgressionTier(_ locationName: String) -> (Int, String) {
    let loc = locationName.lowercased()
    if loc.contains("hotel") || loc.contains("lhow") { return (12, "Lakeview Hotel (Endgame)") }
    if loc.contains("lake") { return (11, "Toluca Lake") }
    if loc.contains("labyrinth") || loc.contains("lhfw") { return (10, "The Labyrinth") }
    if loc.contains("prison") || loc.contains("priow") { return (9, "Toluca Prison") }
    if loc.contains("historical") || loc.contains("hist") { return (8, "Silent Hill Historical Society") }
    if loc.contains("hospitalow") || loc.contains("hosow") { return (6, "Brookhaven Hospital (Otherworld)") }
    if loc.contains("hospital") || loc.contains("hosfw") { return (5, "Brookhaven Hospital") }
    if ["westcity", "wcfw", "rosewater", "jacksinn"].contains(where: { loc.contains($0) }) { return (4, "West South Vale") }
    if loc.contains("bluecreek") || loc.contains("bcaow") { return (3, "Blue Creek Apartments") }
    if loc.contains("woodside") || loc.contains("wsafw") { return (2, "Wood Side Apartments") }
    if loc.contains("eastcity") || loc.contains("ecfw") { return (1, "East South Vale") }
    return (0, "Prologue / Silent Hill Trail")
}

func getMemoTier(_ memoName: String) -> Int {
    if memoName.hasPrefix("LhOW_") || memoName.contains("Hotel") { return 12 }
    if memoName.hasPrefix("LhFW_") { return 10 }
    if memoName.hasPrefix("PriOW_") { return 9 }
    if memoName.hasPrefix("EcOW_") { return 7 }
    if memoName.hasPrefix("HosOW_") { return 6 }
    if memoName.hasPrefix("HosFW_") { return 5 }
    if memoName.hasPrefix("WcFW_") || memoName.contains("End_Bliss") { return 4 }
    if memoName.hasPrefix("WsaFW_") { return 2 }
    if memoName.hasPrefix("EcFW_") { return 1 }
    return 0
}

func getGlimpseTier(_ glimpseIdx1Based: Int) -> Int {
    if glimpseIdx1Based <= 5 { return 1 }
    if glimpseIdx1Based <= 7 { return 2 }
    if glimpseIdx1Based <= 9 { return 3 }
    if glimpseIdx1Based <= 11 { return 4 }
    if glimpseIdx1Based <= 15 { return 5 }
    if glimpseIdx1Based <= 17 { return 8 }
    if glimpseIdx1Based <= 19 { return 9 }
    if glimpseIdx1Based <= 21 { return 10 }
    return 12
}

func getItemTier(_ itemName: String) -> Int {
    if ["End_Reb_LostMemories", "LhOW_LostMemories_Note", "End_Silence_Postcard", "LhOW_312Key", "LhOW_VideoTape"].contains(itemName) || itemName.hasPrefix("LhOW_") {
        return 12
    }
    if itemName.hasPrefix("LhFW_") { return 10 }
    if ["RifleAmmo", "HuntingRifle"].contains(itemName) || itemName.hasPrefix("PriOW_") { return 9 }
    if itemName == "End_Reb_ObsidianGoblet" { return 8 }
    if ["ShotgunAmmo", "Shotgun"].contains(itemName) || itemName.hasPrefix("Hos") { return 5 }
    if ["End_Reb_WhiteChrism", "End_Dog_Key_Full", "End_Silence_KeyofSorrow", "End_Bliss_RustedKey"].contains(itemName)
        || itemName.hasPrefix("WcFW_") || itemName.contains("End_Bliss") {
        return 4
    }
    if itemName.hasPrefix("BcaOW_") { return 3 }
    if itemName.hasPrefix("WsaFW_") { return 2 }
    if ["End_Reb_CrimsonCeremony", "End_UFO_ChannelingStone", "Pistol", "HandgunAmmo", "Chainsaw", "IronPipe", "HealthDrink", "Syringe"].contains(itemName)
        || itemName.hasPrefix("EcFW_") {
        return 1
    }
    return 0
}

// MARK: - Save I/O & zlib

func getLatestSave(saveDir: String = defaultSaveDir) -> String? {
    let fm = FileManager.default
    guard let files = try? fm.contentsOfDirectory(atPath: saveDir) else { return nil }
    var best: (path: String, mtime: Date)? = nil
    for f in files where f.hasPrefix("SaveGameData_") && f.hasSuffix(".sav") && !f.contains(".bak_") {
        let full = "\(saveDir)/\(f)"
        let mtime = ((try? fm.attributesOfItem(atPath: full))?[.modificationDate] as? Date) ?? .distantPast
        if best == nil || mtime > best!.mtime {
            best = (full, mtime)
        }
    }
    return best?.path
}

enum SaveError: Error, LocalizedError {
    case missingContainer
    case zlibFailed(Int32)
    case lengthMismatch

    var errorDescription: String? {
        switch self {
        case .missingContainer: return "Invalid save format: Missing YDBx container."
        case .zlibFailed(let code): return "zlib operation failed with code \(code)."
        case .lengthMismatch: return "Decompression length mismatch."
        }
    }
}

func readDecompressed(_ savePath: String) throws -> (rawData: Data, ydbxIdx: Int, decomp: Data) {
    let rawData = try Data(contentsOf: URL(fileURLWithPath: savePath))
    guard let ydbxRange = rawData.firstRange(of: Data("YDBx".utf8)) else {
        throw SaveError.missingContainer
    }
    let ydbxIdx = ydbxRange.lowerBound
    let compLen = Int(rawData.readUInt32LE(at: ydbxIdx + 4))
    let uncompLen = Int(rawData.readUInt32LE(at: ydbxIdx + 8))
    let zlibStart = ydbxIdx + 12

    var destLen = uLong(uncompLen)
    var decompBytes = [UInt8](repeating: 0, count: uncompLen)
    let rc: Int32 = rawData.withUnsafeBytes { rawPtr in
        let srcPtr = rawPtr.baseAddress!.assumingMemoryBound(to: UInt8.self).advanced(by: zlibStart)
        return uncompress(&decompBytes, &destLen, srcPtr, uLong(compLen))
    }
    guard rc == Z_OK else { throw SaveError.zlibFailed(rc) }
    guard Int(destLen) == uncompLen else { throw SaveError.lengthMismatch }

    return (rawData, ydbxIdx, Data(decompBytes))
}

func writeRepacked(_ savePath: String, rawData: Data, ydbxIdx: Int, decomp: Data) throws -> String {
    let df = DateFormatter()
    df.dateFormat = "yyyyMMdd_HHmmss"
    let backupPath = "\(savePath).bak_\(df.string(from: Date()))"
    let fm = FileManager.default
    if fm.fileExists(atPath: backupPath) {
        try fm.removeItem(atPath: backupPath)
    }
    try fm.copyItem(atPath: savePath, toPath: backupPath)

    var destLen = compressBound(uLong(decomp.count))
    var compBytes = [UInt8](repeating: 0, count: Int(destLen))
    let rc: Int32 = decomp.withUnsafeBytes { srcPtr in
        let base = srcPtr.baseAddress!.assumingMemoryBound(to: UInt8.self)
        return compress2(&compBytes, &destLen, base, uLong(decomp.count), Z_DEFAULT_COMPRESSION)
    }
    guard rc == Z_OK else { throw SaveError.zlibFailed(rc) }

    var repacked = Data()
    repacked.append(rawData.subdata(in: 0..<(ydbxIdx + 4)))
    repacked.append(Data.uint32LE(UInt32(destLen)))
    repacked.append(Data.uint32LE(UInt32(decomp.count)))
    repacked.append(contentsOf: compBytes[0..<Int(destLen)])

    try repacked.write(to: URL(fileURLWithPath: savePath), options: .atomic)
    return backupPath
}

// MARK: - Save modifiers

@discardableResult
func setPlayerHealth(_ decomp: inout Data, newHP: Float = 100.0) -> Bool {
    guard let hpRange = decomp.firstRange(of: healthHeader) else { return false }
    decomp.writeFloatLE(newHP, at: hpRange.upperBound)
    return true
}

func getPlayerHealth(_ decomp: Data) -> Float? {
    guard let hpRange = decomp.firstRange(of: healthHeader) else { return nil }
    return decomp.readFloatLE(at: hpRange.upperBound)
}

func getItemQuantity(_ decomp: Data, _ itemName: String) -> UInt32? {
    let target = Data(itemName.utf8) + Data([0x00])
    var pos = 0
    while let found = decomp.firstRange(of: target, in: pos..<decomp.count) {
        let winEnd = min(found.lowerBound + 150, decomp.count)
        if let qRange = decomp.firstRange(of: propertyHeader, in: found.lowerBound..<winEnd) {
            return decomp.readUInt32LE(at: qRange.upperBound)
        }
        pos = found.upperBound
    }
    return nil
}

@discardableResult
func setItemQuantity(_ decomp: inout Data, _ itemName: String, _ newQty: UInt32) -> (Bool, UInt32?) {
    let target = Data(itemName.utf8) + Data([0x00])
    var pos = 0
    while let found = decomp.firstRange(of: target, in: pos..<decomp.count) {
        let winEnd = min(found.lowerBound + 150, decomp.count)
        if let qRange = decomp.firstRange(of: propertyHeader, in: found.lowerBound..<winEnd) {
            let oldVal = decomp.readUInt32LE(at: qRange.upperBound)
            decomp.writeUInt32LE(newQty, at: qRange.upperBound)
            return (true, oldVal)
        }
        pos = found.upperBound
    }
    return (false, nil)
}

let pipeToken = Data([0x09, 0x00, 0x00, 0x00]) + Data("IronPipe\0".utf8)
let chainsawToken = Data([0x09, 0x00, 0x00, 0x00]) + Data("Chainsaw\0".utf8)

func getWeaponStatus(_ decomp: Data) -> String {
    if decomp.firstRange(of: chainsawToken) != nil { return "Chainsaw" }
    if decomp.firstRange(of: pipeToken) != nil { return "Iron Pipe" }
    return "Unknown"
}

@discardableResult
func setWeapon(_ decomp: inout Data, toChainsaw: Bool = true) -> Bool {
    if toChainsaw {
        if decomp.firstRange(of: chainsawToken) != nil { return true }
        if decomp.firstRange(of: pipeToken) != nil {
            var pos = 0
            while let found = decomp.firstRange(of: pipeToken, in: pos..<decomp.count) {
                decomp.replaceSubrange(found, with: chainsawToken)
                pos = found.lowerBound + chainsawToken.count
            }
            return true
        }
    } else if decomp.firstRange(of: chainsawToken) != nil {
        var pos = 0
        while let found = decomp.firstRange(of: chainsawToken, in: pos..<decomp.count) {
            decomp.replaceSubrange(found, with: pipeToken)
            pos = found.lowerBound + pipeToken.count
        }
        return true
    }
    return false
}

func makeCollectedItemStruct(_ itemName: String, quantity: UInt32 = 1) -> Data {
    let nameBytes = Data(itemName.utf8) + Data([0x00])
    let propSize = UInt64(nameBytes.count + 4)
    var entry = Data([0x0c, 0x00, 0x00, 0x00])
    entry.append(Data("ItemRowName\0".utf8))
    entry.append(Data([0x0d, 0x00, 0x00, 0x00]))
    entry.append(Data("NameProperty\0".utf8))
    entry.append(Data.uint64LE(propSize))
    entry.append(0x00)
    entry.append(Data.uint32LE(UInt32(nameBytes.count)))
    entry.append(nameBytes)
    entry.append(Data([0x09, 0x00, 0x00, 0x00]))
    entry.append(propertyHeader)
    entry.append(Data.uint32LE(quantity))
    entry.append(Data([0x05, 0x00, 0x00, 0x00]))
    entry.append(Data("None\0".utf8))
    return entry
}

@discardableResult
func injectCollectedItem(_ decomp: inout Data, _ itemName: String, quantity: UInt32 = 1, maxTier: Int? = nil) -> (Bool, String) {
    if let maxTier {
        let tier = getItemTier(itemName)
        if tier > maxTier {
            return (false, "Progression Guard: Skipped \(itemName) (Requires Stage \(tier), Save is Stage \(maxTier))")
        }
    }

    let nameBytes = Data(itemName.utf8) + Data([0x00])
    let nameEntry = Data.uint32LE(UInt32(nameBytes.count)) + nameBytes

    // 1. SkipInvestigationItems
    let siiMarker = Data([0x17, 0x00, 0x00, 0x00]) + Data("SkipInvestigationItems\0".utf8)
    if let siiRange = decomp.firstRange(of: siiMarker) {
        let siiPos = siiRange.lowerBound
        let siiDsPos = siiPos + 45
        let siiCntPos = siiPos + 71
        let oldDs = Int(decomp.readUInt64LE(at: siiDsPos))
        let oldCnt = decomp.readUInt32LE(at: siiCntPos)
        let payloadRange = (siiCntPos + 4)..<(siiCntPos + oldDs)
        if decomp.firstRange(of: nameEntry, in: payloadRange) == nil {
            decomp.writeUInt64LE(UInt64(oldDs + nameEntry.count), at: siiDsPos)
            decomp.writeUInt32LE(oldCnt + 1, at: siiCntPos)
            let insertPos = siiCntPos + oldDs
            decomp.insert(contentsOf: nameEntry, at: insertPos)
        }
    }

    // 2. CollectedItems
    let ciMarker = Data([0x0f, 0x00, 0x00, 0x00]) + Data("CollectedItems\0".utf8)
    guard let ciRange = decomp.firstRange(of: ciMarker) else {
        return (false, "CollectedItems array not found in save")
    }
    let ciPos = ciRange.lowerBound
    let ciAdsPos = ciPos + 37
    let ciCntPos = ciPos + 65
    let ciSdsPos = ciPos + 107
    let oldAds = Int(decomp.readUInt64LE(at: ciAdsPos))
    let oldCnt = decomp.readUInt32LE(at: ciCntPos)
    let oldSds = Int(decomp.readUInt64LE(at: ciSdsPos))

    let itemsRange = (ciPos + 156)..<(ciPos + 156 + oldSds)
    if decomp.firstRange(of: nameBytes, in: itemsRange) != nil {
        setItemQuantity(&decomp, itemName, quantity)
        return (true, "Already in inventory (updated quantity)")
    }

    let entry = makeCollectedItemStruct(itemName, quantity: quantity)
    decomp.writeUInt64LE(UInt64(oldAds + entry.count), at: ciAdsPos)
    decomp.writeUInt32LE(oldCnt + 1, at: ciCntPos)
    decomp.writeUInt64LE(UInt64(oldSds + entry.count), at: ciSdsPos)
    let insertPosCi = ciPos + 156 + oldSds
    decomp.insert(contentsOf: entry, at: insertPosCi)

    return (true, "Injected \(itemName) (Qty: \(quantity))")
}

@discardableResult
func injectMemo(_ decomp: inout Data, _ memoName: String, maxTier: Int? = nil) -> (Bool, String) {
    if let maxTier {
        let tier = getMemoTier(memoName)
        if tier > maxTier {
            return (false, "Progression Guard: Skipped \(memoName) (Requires Stage \(tier), Save is Stage \(maxTier))")
        }
    }

    let nameBytes = Data(memoName.utf8) + Data([0x00])
    let nameEntry = Data.uint32LE(UInt32(nameBytes.count)) + nameBytes

    let mMarker = Data([0x13, 0x00, 0x00, 0x00]) + Data("MemosItemsPickedUp\0".utf8)
    if let mRange = decomp.firstRange(of: mMarker) {
        let mPos = mRange.lowerBound
        let mDsPos = mPos + 41
        let mCntPos = mPos + 67
        let oldDs = Int(decomp.readUInt64LE(at: mDsPos))
        let oldCnt = decomp.readUInt32LE(at: mCntPos)
        let memosRange = (mCntPos + 4)..<(mCntPos + oldDs)
        if decomp.firstRange(of: nameEntry, in: memosRange) == nil {
            decomp.writeUInt64LE(UInt64(oldDs + nameEntry.count), at: mDsPos)
            decomp.writeUInt32LE(oldCnt + 1, at: mCntPos)
            let insertPosM = mCntPos + oldDs
            decomp.insert(contentsOf: nameEntry, at: insertPosM)
        }
    }

    injectCollectedItem(&decomp, memoName, quantity: 1, maxTier: maxTier)
    return (true, "Injected Memo: \(memoName)")
}

@discardableResult
func injectGlimpse(_ decomp: inout Data, _ guidHexInput: String, maxTier: Int? = nil) -> (Bool, String) {
    let guidHex = guidHexInput.lowercased()
    guard let guidBytes = Data(hexString: guidHex), guidBytes.count == 16 else {
        return (false, "Invalid 32-char GUID: \(guidHexInput)")
    }

    if let maxTier {
        if let idx = allGlimpses.firstIndex(where: { $0.guid.lowercased() == guidHex }) {
            let idx1Based = idx + 1
            let tier = getGlimpseTier(idx1Based)
            if tier > maxTier {
                return (false, String(format: "Progression Guard: Skipped Glimpse #%02d (Requires Stage %d, Save is Stage %d)", idx1Based, tier, maxTier))
            }
        }
    }

    let gMarker = Data([0x0f, 0x00, 0x00, 0x00]) + Data("GlimpsesOfPast\0".utf8)
    guard let gRange = decomp.firstRange(of: gMarker) else {
        return (false, "GlimpsesOfPast array not found in save")
    }
    let gPos = gRange.lowerBound
    let gCnt = Int(decomp.readUInt32LE(at: gPos + 19))
    let existingRange = (gPos + 23)..<(gPos + 23 + gCnt * 16)
    if decomp.firstRange(of: guidBytes, in: existingRange) != nil {
        return (false, "Glimpse already registered in save")
    }

    decomp.writeUInt32LE(UInt32(gCnt + 1), at: gPos + 19)
    let insertPosG = gPos + 23 + gCnt * 16
    decomp.insert(contentsOf: guidBytes, at: insertPosG)
    return (true, "Injected Glimpse \(guidHex)")
}

// MARK: - Status & Backup

struct SaveStats {
    let hp: Float?
    let hg: UInt32
    let sg: UInt32
    let rf: UInt32
    let hd: UInt32
    let syr: UInt32
    let wpn: String
    let mCnt: UInt32
    let gCnt: UInt32
    let endItemsCnt: Int
    let totalEndItems: Int
}

func getSaveStats(_ decomp: Data) -> SaveStats {
    let hp = getPlayerHealth(decomp)
    let hg = getItemQuantity(decomp, "HandgunAmmo") ?? 0
    let sg = getItemQuantity(decomp, "ShotgunAmmo") ?? 0
    let rf = getItemQuantity(decomp, "RifleAmmo") ?? 0
    let hd = getItemQuantity(decomp, "HealthDrink") ?? 0
    let syr = getItemQuantity(decomp, "Syringe") ?? 0
    let wpn = getWeaponStatus(decomp)

    var mCnt: UInt32 = 0
    let mMarker = Data([0x13, 0x00, 0x00, 0x00]) + Data("MemosItemsPickedUp\0".utf8)
    if let mRange = decomp.firstRange(of: mMarker) {
        mCnt = decomp.readUInt32LE(at: mRange.lowerBound + 67)
    }

    var gCnt: UInt32 = 0
    let gMarker = Data([0x0f, 0x00, 0x00, 0x00]) + Data("GlimpsesOfPast\0".utf8)
    if let gRange = decomp.firstRange(of: gMarker) {
        gCnt = decomp.readUInt32LE(at: gRange.lowerBound + 19)
    }

    var endItemsCnt = 0
    var totalEndItems = 0
    for cat in endingItems {
        for item in cat.items {
            totalEndItems += 1
            if decomp.firstRange(of: Data(item.id.utf8)) != nil {
                endItemsCnt += 1
            }
        }
    }

    return SaveStats(
        hp: hp, hg: hg, sg: sg, rf: rf, hd: hd, syr: syr,
        wpn: wpn, mCnt: mCnt, gCnt: gCnt,
        endItemsCnt: endItemsCnt, totalEndItems: totalEndItems
    )
}

func printStatus(_ savePath: String) throws {
    let (rawData, _, decomp) = try readDecompressed(savePath)
    let fname = URL(fileURLWithPath: savePath).lastPathComponent
    let attrs = try? FileManager.default.attributesOfItem(atPath: savePath)
    let modDate = (attrs?[.modificationDate] as? Date) ?? Date()
    let df = DateFormatter()
    df.dateFormat = "yyyy-MM-dd HH:mm:ss"
    let mtime = df.string(from: modDate)

    let stats = getSaveStats(decomp)
    let loc = getSaveLocation(rawData)
    let (tier, tierDesc) = getProgressionTier(loc)

    let hpStr = stats.hp.map { String(format: "%.0f / 100", $0) } ?? "Unknown"
    let sep = String(repeating: "-", count: 52)
    print("\n📂 Target Save: \(fname) (Modified: \(mtime))")
    print("📍 Location   : \(loc) (Stage \(tier)/12: \(tierDesc))")
    print(sep)
    print("  ❤️  Player Health       : \(hpStr)")
    print("  ❤️  Health Drinks       : \(stats.hd)")
    print("  ❤️  Syringes            : \(stats.syr)")
    print("  🔫  Handgun Ammo        : \(stats.hg)")
    print("  🔫  Shotgun Ammo        : \(stats.sg)")
    print("  🔫  Hunting Rifle Ammo  : \(stats.rf)")
    print("  🪚  Equipped Melee      : \(stats.wpn)")
    print("  📖  Memos (Archivist)   : \(stats.mCnt) / 70")
    print("  👁️  Glimpses (Echoes)   : \(stats.gCnt) / 26")
    print("  🔑  Ending/Key Items    : \(stats.endItemsCnt) / \(stats.totalEndItems)")
    print(sep)
}

@discardableResult
func restoreLatestBackup(saveDir: String = defaultSaveDir) -> Bool {
    let fm = FileManager.default
    guard let files = try? fm.contentsOfDirectory(atPath: saveDir) else {
        print("❌ No backup files found to restore.")
        return false
    }
    var latest: (path: String, mtime: Date)? = nil
    for f in files where f.hasPrefix("SaveGameData_") && f.contains(".sav.bak_") {
        let full = "\(saveDir)/\(f)"
        let mtime = ((try? fm.attributesOfItem(atPath: full))?[.modificationDate] as? Date) ?? .distantPast
        if latest == nil || mtime > latest!.mtime {
            latest = (full, mtime)
        }
    }
    guard let bak = latest else {
        print("❌ No backup files found to restore.")
        return false
    }
    guard let baseRange = bak.path.range(of: ".bak_") else { return false }
    let baseName = String(bak.path[..<baseRange.lowerBound])
    do {
        if fm.fileExists(atPath: baseName) {
            try fm.removeItem(atPath: baseName)
        }
        try fm.copyItem(atPath: bak.path, toPath: baseName)
        let baseFile = URL(fileURLWithPath: baseName).lastPathComponent
        let bakFile = URL(fileURLWithPath: bak.path).lastPathComponent
        print("🛡️  Restored \(baseFile) from \(bakFile)")
        return true
    } catch {
        print("❌ Restore failed: \(error.localizedDescription)")
        return false
    }
}

// MARK: - Cheat Application

@discardableResult
func applyCheats(
    savePath: String,
    ammo: Bool = false,
    health: Bool = false,
    maxHP: Bool = false,
    chainsaw: Bool? = nil,
    allMemosFlag: Bool = false,
    allGlimpsesFlag: Bool = false,
    allPhotosFlag: Bool = false,
    maxSafe: Bool = false,
    guardEnabled: Bool = true,
    customMemos: [String] = [],
    customGlimpses: [String] = []
) throws -> String? {
    var (rawData, ydbxIdx, decomp) = try readDecompressed(savePath)
    let fname = URL(fileURLWithPath: savePath).lastPathComponent
    let loc = getSaveLocation(rawData)
    let (tier, tierDesc) = getProgressionTier(loc)
    let effectiveGuardTier: Int? = guardEnabled ? tier : nil
    let sep = String(repeating: "-", count: 52)

    print("\n📂 Applying modifications to: \(fname)")
    print("📍 Location: \(loc) (Stage \(tier)/12: \(tierDesc))")
    print("🛡️  Progression Guard: [\(guardEnabled ? "ENABLED" : "DISABLED (UNSAFE)")]")
    print(sep)

    var changesMade = 0

    if maxSafe {
        print("⚡ Applying Maximum Safe Progression for Stage \(tier) (\(tierDesc))...")
        setPlayerHealth(&decomp, newHP: 100.0)
        setItemQuantity(&decomp, "HandgunAmmo", 9999)
        if tier >= 5 { setItemQuantity(&decomp, "ShotgunAmmo", 9999) }
        if tier >= 9 { setItemQuantity(&decomp, "RifleAmmo", 9999) }
        setItemQuantity(&decomp, "HealthDrink", 999)
        setItemQuantity(&decomp, "Syringe", 999)
        setWeapon(&decomp, toChainsaw: true)

        var mAdded = 0
        for m in allMemos where getMemoTier(m) <= tier {
            if injectMemo(&decomp, m, maxTier: tier).0 { mAdded += 1 }
        }
        var gAdded = 0
        for (i, g) in allGlimpses.enumerated() where getGlimpseTier(i + 1) <= tier {
            if injectGlimpse(&decomp, g.guid, maxTier: tier).0 { gAdded += 1 }
        }
        print("  ✅ Safe Injections Complete: +\(mAdded) Memos, +\(gAdded) Glimpses")
        changesMade += 1
    }

    if ammo {
        setItemQuantity(&decomp, "HandgunAmmo", 9999)
        if !guardEnabled || tier >= 5 { setItemQuantity(&decomp, "ShotgunAmmo", 9999) }
        if !guardEnabled || tier >= 9 { setItemQuantity(&decomp, "RifleAmmo", 9999) }
        print("  🔫  Ammo (Handgun/Shotgun/Rifle)     : 9,999 [APPLIED]")
        changesMade += 1
    }

    if health {
        for item in ["HealthDrink", "Syringe"] {
            setItemQuantity(&decomp, item, 999)
        }
        print("  ❤️  Healing Items (Drinks/Syringes): 999 [APPLIED]")
        changesMade += 1
    }

    if maxHP {
        setPlayerHealth(&decomp, newHP: 100.0)
        print("  ❤️  Player Health                   : 100% Full [APPLIED]")
        changesMade += 1
    }

    if let chainsaw {
        if chainsaw {
            setWeapon(&decomp, toChainsaw: true)
            print("  🪚  Melee Weapon                   : NG+ Chainsaw [APPLIED]")
        } else {
            setWeapon(&decomp, toChainsaw: false)
            print("  🦯  Melee Weapon                   : Iron Pipe [RESTORED]")
        }
        changesMade += 1
    }

    if allMemosFlag {
        var count = 0
        var skipped = 0
        for m in allMemos {
            if injectMemo(&decomp, m, maxTier: effectiveGuardTier).0 { count += 1 } else { skipped += 1 }
        }
        print("  📖  Memos                          : \(count) Injected (\(skipped) skipped by guard) [APPLIED]")
        changesMade += 1
    }

    if allGlimpsesFlag {
        var count = 0
        var skipped = 0
        for g in allGlimpses {
            if injectGlimpse(&decomp, g.guid, maxTier: effectiveGuardTier).0 { count += 1 } else { skipped += 1 }
        }
        print("  👁️  Glimpses of the Past           : \(count) Injected (\(skipped) skipped by guard) [APPLIED]")
        changesMade += 1
    }

    if allPhotosFlag {
        for p in allStrangePhotos {
            injectCollectedItem(&decomp, p, quantity: 1, maxTier: effectiveGuardTier)
        }
        print("  📷  Strange Photos                 : Injected [APPLIED]")
        changesMade += 1
    }

    for memoName in customMemos {
        let (_, msg) = injectMemo(&decomp, memoName, maxTier: effectiveGuardTier)
        print("  📝  Custom Memo                    : \(msg) [APPLIED]")
        changesMade += 1
    }

    for g in customGlimpses {
        let (_, msg) = injectGlimpse(&decomp, g, maxTier: effectiveGuardTier)
        print("  👁️  Custom Glimpse                 : \(msg) [APPLIED]")
        changesMade += 1
    }

    if changesMade == 0 {
        print("  ℹ️  No changes selected. Save file left untouched.")
        return nil
    }

    print(sep)
    let bak = try writeRepacked(savePath, rawData: rawData, ydbxIdx: ydbxIdx, decomp: decomp)
    let bakName = URL(fileURLWithPath: bak).lastPathComponent
    print("🛡️  Backup created: \(bakName)")
    print("✅ \(fname) updated successfully! Ready to load.")
    return bak
}

// MARK: - Interactive CLI

func prompt(_ text: String) -> String? {
    print(text, terminator: "")
    fflush(stdout)
    return readLine()
}

func subMenuCustomInjections() -> ([String], [String]) {
    var customMemos: [String] = []
    var customGlimpses: [String] = []
    let banner = String(repeating: "=", count: 52)
    let sep = String(repeating: "-", count: 52)

    while true {
        print("\n\(banner)")
        print("   🔍 CUSTOM MEMO & GLIMPSE INJECTOR")
        print(banner)
        print("SELECT INJECTION TYPE:")
        print("  [1] Select Individual Memo from Catalog (70 available)")
        print("  [2] Select Individual Glimpse from Catalog (26 available)")
        print("  [3] Type Exact Memo Row Name to Inject")
        print("  [B] Back to Main Menu")
        print(sep)
        if !customMemos.isEmpty || !customGlimpses.isEmpty {
            print("QUEUED CUSTOM INJECTIONS:")
            for m in customMemos { print("  • Memo: \(m)") }
            for g in customGlimpses { print("  • Glimpse: \(g)") }
            print(sep)
        }

        guard let raw = prompt("Select an option [B]: ") else { break }
        let ch = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if ch.isEmpty || ch == "B" {
            break
        } else if ch == "1" {
            let filterStr = (prompt("\nEnter search filter for memos (or press Enter for all): ") ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let filtered = filterStr.isEmpty ? allMemos : allMemos.filter { $0.lowercased().contains(filterStr) }
            for (idx, m) in filtered.prefix(20).enumerated() {
                print("  [\(idx + 1)] \(m)")
            }
            if filtered.count > 20 {
                print("  ... (\(filtered.count - 20) more, refine search)")
            }
            let selStr = (prompt("Select memo index (or 0 to cancel): ") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if let sel = Int(selStr), sel >= 1, sel <= min(20, filtered.count) {
                customMemos.append(filtered[sel - 1])
                print("✅ Queued memo: \(filtered[sel - 1])")
            }
        } else if ch == "2" {
            print("\nGlimpses Catalog (1-26):")
            for (idx, item) in allGlimpses.enumerated() {
                print(String(format: "  [%02d] %@", idx + 1, item.name))
            }
            let selStr = (prompt("Select glimpse index (1-26): ") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if let sel = Int(selStr), sel >= 1, sel <= allGlimpses.count {
                customGlimpses.append(allGlimpses[sel - 1].guid)
                print("✅ Queued: \(allGlimpses[sel - 1].name)")
            }
        } else if ch == "3" {
            let name = (prompt("\nEnter exact memo row name: ") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty {
                customMemos.append(name)
                print("✅ Queued memo: \(name)")
            }
        }
    }

    return (customMemos, customGlimpses)
}

func interactiveCLI(_ savePath: String) throws {
    var optAmmo = false
    var optHealth = false
    var optMaxHP = false
    var optChainsaw = false
    var optAllMemos = false
    var optAllGlimpses = false
    var optAllPhotos = false
    var optGuard = true
    var queuedMemos: [String] = []
    var queuedGlimpses: [String] = []
    let banner = String(repeating: "=", count: 52)
    let sep = String(repeating: "-", count: 52)

    while true {
        print("\n\(banner)")
        print("   🎮 SILENT HILL 2 REMAKE — SAVE CHEAT & INJECTOR")
        print(banner)
        print("⚠️  STABILITY NOTICE: Injecting items/memos ahead of your")
        print("    story zone causes UE5 level streaming crashes.")
        print("    Keep Progression Guard [ON] for crash-safe saves!")
        print(banner)
        try printStatus(savePath)

        print("SELECT CHEATS & INJECTIONS (All OFF by default):")
        print("  [1] Max Ammo (Handgun / Shotgun / Rifle)     : [\(optAmmo ? "ON" : "OFF")]")
        print("  [2] Max Healing Items (999 Drinks, Syringes) : [\(optHealth ? "ON" : "OFF")]")
        print("  [3] Full Player Health (100% HP)             : [\(optMaxHP ? "ON" : "OFF")]")
        print("  [4] Equip NG+ Chainsaw                       : [\(optChainsaw ? "ON" : "OFF")]")
        print("  [5] Inject Memos (Archivist Trophy)          : [\(optAllMemos ? "ON" : "OFF")]")
        print("  [6] Inject Glimpses of the Past (Echoes)     : [\(optAllGlimpses ? "ON" : "OFF")]")
        print("  [7] Inject Strange Photos                    : [\(optAllPhotos ? "ON" : "OFF")]")
        print("  [8] Custom Memo / Glimpse Selector...        : (\(queuedMemos.count + queuedGlimpses.count) queued)")
        print("  [0] Toggle Progression Guard                 : [\(optGuard ? "ENABLED (Safe)" : "DISABLED (Warning: Can Crash)")]")
        print("\nQUICK ACTIONS:")
        print("  [S] Maximize Safe Progression (Safe memos/glimpses/ammo for current area)")
        print("  [A] Apply Selected Cheats to Save")
        print("  [R] Restore Latest Backup")
        print("  [Q] Quit")
        print(sep)

        guard let raw = prompt("Select an option [A]: ") else {
            print("\nExiting.")
            return
        }
        let choice = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        switch choice {
        case "S":
            try applyCheats(savePath: savePath, maxSafe: true, guardEnabled: true)
            return
        case "", "A":
            try applyCheats(
                savePath: savePath,
                ammo: optAmmo,
                health: optHealth,
                maxHP: optMaxHP,
                chainsaw: optChainsaw ? true : nil,
                allMemosFlag: optAllMemos,
                allGlimpsesFlag: optAllGlimpses,
                allPhotosFlag: optAllPhotos,
                guardEnabled: optGuard,
                customMemos: queuedMemos,
                customGlimpses: queuedGlimpses
            )
            return
        case "1": optAmmo.toggle()
        case "2": optHealth.toggle()
        case "3": optMaxHP.toggle()
        case "4": optChainsaw.toggle()
        case "5": optAllMemos.toggle()
        case "6": optAllGlimpses.toggle()
        case "7": optAllPhotos.toggle()
        case "0": optGuard.toggle()
        case "8":
            let (memos, glimpses) = subMenuCustomInjections()
            queuedMemos.append(contentsOf: memos)
            queuedGlimpses.append(contentsOf: glimpses)
        case "R":
            let dir = URL(fileURLWithPath: savePath).deletingLastPathComponent().path
            restoreLatestBackup(saveDir: dir)
            return
        case "Q":
            print("Exiting.")
            return
        default:
            break
        }
    }
}

// MARK: - Argument Parsing & Entrypoint

func printHelp() {
    print("""
    Silent Hill 2 Save Cheat & Item Injector CLI

    USAGE:
      sh2_cheat.swift [OPTIONS]

    OPTIONS:
      -s, --save <PATH>          Target specific .sav file
      -d, --dir <PATH>           Save directory (default: \(defaultSaveDir))
          --status               Print save status and exit
      -r, --restore              Restore latest backup and exit
          --max-safe             Inject maximum safe memos, echoes, and items for current location
          --ammo                 Set 9,999 ammo for unlocked weapons
          --health               Set 999 Health Drinks and Syringes
          --max-hp               Restore player HP to 100%
          --chainsaw             Equip NG+ Chainsaw
          --pipe                 Revert melee weapon to Iron Pipe
          --all-memos            [CAUTION] Inject Memos (can crash if world actors are unloaded)
          --all-glimpses         [CAUTION] Inject Glimpses of the Past (can crash if world actors are unloaded)
          --all-photos           Inject Strange Photos (filtered by Progression Guard)
          --no-guard, --force    Disable Progression Guard (Warning: premature items may crash game)
          --inject-memo <NAME>   Inject specific memo by row name
          --inject-glimpse <ID>  Inject specific glimpse by index (1-26) or 32-char GUID
      -h, --help                 Show this help message and exit
    """)
}

func run() throws {
    let args = Array(CommandLine.arguments.dropFirst())
    var saveArg: String? = nil
    var dirArg = defaultSaveDir
    var flagStatus = false
    var flagRestore = false
    var flagMaxSafe = false
    var flagAmmo = false
    var flagHealth = false
    var flagMaxHP = false
    var flagChainsaw = false
    var flagPipe = false
    var flagAllMemos = false
    var flagAllGlimpses = false
    var flagAllPhotos = false
    var flagNoGuard = false
    var customMemos: [String] = []
    var customGlimpses: [String] = []

    var i = 0
    while i < args.count {
        let arg = args[i]
        switch arg {
        case "-h", "--help":
            printHelp()
            return
        case "-s", "--save":
            i += 1
            guard i < args.count else { fputs("❌ Missing value for \(arg)\n", stderr); exit(2) }
            saveArg = args[i]
        case "-d", "--dir":
            i += 1
            guard i < args.count else { fputs("❌ Missing value for \(arg)\n", stderr); exit(2) }
            dirArg = args[i]
        case "--status": flagStatus = true
        case "-r", "--restore": flagRestore = true
        case "--max-safe": flagMaxSafe = true
        case "--ammo": flagAmmo = true
        case "--health": flagHealth = true
        case "--max-hp": flagMaxHP = true
        case "--chainsaw": flagChainsaw = true
        case "--pipe": flagPipe = true
        case "--all-memos": flagAllMemos = true
        case "--all-glimpses": flagAllGlimpses = true
        case "--all-photos": flagAllPhotos = true
        case "--no-guard", "--force": flagNoGuard = true
        case "--inject-memo":
            i += 1
            guard i < args.count else { fputs("❌ Missing value for \(arg)\n", stderr); exit(2) }
            customMemos.append(args[i])
        case "--inject-glimpse":
            i += 1
            guard i < args.count else { fputs("❌ Missing value for \(arg)\n", stderr); exit(2) }
            let gIn = args[i]
            if let idx = Int(gIn), idx >= 1, idx <= allGlimpses.count {
                customGlimpses.append(allGlimpses[idx - 1].guid)
            } else {
                customGlimpses.append(gIn)
            }
        default:
            fputs("❌ Unknown option: \(arg)\n", stderr)
            printHelp()
            exit(2)
        }
        i += 1
    }

    if flagRestore {
        restoreLatestBackup(saveDir: dirArg)
        return
    }

    let savePath: String
    if let explicit = saveArg {
        savePath = explicit
    } else if let latest = getLatestSave(saveDir: dirArg) {
        savePath = latest
    } else {
        print("❌ No .sav files found in \(dirArg)")
        exit(1)
    }

    var isDir: ObjCBool = false
    guard FileManager.default.fileExists(atPath: savePath, isDirectory: &isDir), !isDir.boolValue else {
        print("❌ File not found: \(savePath)")
        exit(1)
    }

    if flagStatus {
        try printStatus(savePath)
        return
    }

    let nonInteractive = flagMaxSafe || flagAmmo || flagHealth || flagMaxHP || flagChainsaw
        || flagPipe || flagAllMemos || flagAllGlimpses || flagAllPhotos
        || !customMemos.isEmpty || !customGlimpses.isEmpty

    if nonInteractive {
        let chainsawVal: Bool? = flagChainsaw ? true : (flagPipe ? false : nil)
        try applyCheats(
            savePath: savePath,
            ammo: flagAmmo,
            health: flagHealth,
            maxHP: flagMaxHP,
            chainsaw: chainsawVal,
            allMemosFlag: flagAllMemos,
            allGlimpsesFlag: flagAllGlimpses,
            allPhotosFlag: flagAllPhotos,
            maxSafe: flagMaxSafe,
            guardEnabled: !flagNoGuard,
            customMemos: customMemos,
            customGlimpses: customGlimpses
        )
    } else {
        try interactiveCLI(savePath)
    }
}

do {
    try run()
} catch {
    fputs("❌ Error: \(error.localizedDescription)\n", stderr)
    exit(1)
}
