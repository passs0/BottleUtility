#!/bin/zsh
set -euo pipefail

BOTTLES_DIR="$HOME/Library/Application Support/CrossOver/Bottles"
CX_BIN="/Applications/CrossOver.app/Contents/SharedSupport/CrossOver/bin"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "========================================================"
echo "  RE9-CrossOver-Fix — Resident Evil Requiem on macOS"
echo "========================================================"

if [[ ! -d "$CX_BIN" ]]; then
  echo "❌ Error: CrossOver.app not found at /Applications/CrossOver.app"
  exit 1
fi

# 1. Auto-detect the bottle containing Resident Evil Requiem (re9.exe)
TARGET_BOTTLE=""
RE9_EXE=""

if [[ $# -ge 1 ]]; then
  TARGET_BOTTLE="$BOTTLES_DIR/$1"
  if [[ -d "$TARGET_BOTTLE" ]]; then
    RE9_EXE="$(find "$TARGET_BOTTLE/drive_c" -maxdepth 4 -iname "re9.exe" 2>/dev/null | head -n 1)"
  fi
else
  for b in "$BOTTLES_DIR"/*(/N); do
    found="$(find "$b/drive_c" -maxdepth 4 -iname "re9.exe" 2>/dev/null | head -n 1)"
    if [[ -n "$found" ]]; then
      TARGET_BOTTLE="$b"
      RE9_EXE="$found"
      break
    fi
  done
fi

if [[ -z "$TARGET_BOTTLE" || -z "$RE9_EXE" || ! -f "$RE9_EXE" ]]; then
  echo "❌ Error: Could not locate re9.exe in any CrossOver bottle."
  echo "Usage: ./install.sh \"<Bottle Name>\""
  exit 1
fi

BOTTLE_NAME="$(basename "$TARGET_BOTTLE")"
RE9_DIR="$(dirname "$RE9_EXE")"

echo "✅ Found Resident Evil Requiem in bottle: $BOTTLE_NAME"
echo "   Game directory: $RE9_DIR"

# 2. Build and install native re9_focus helper & focus_and_hide_cursor.sh
if command -v swiftc >/dev/null 2>&1 && [[ -f "$SCRIPT_DIR/src/re9_focus.swift" ]]; then
  swiftc -Osize -framework Cocoa "$SCRIPT_DIR/src/re9_focus.swift" -o "$TARGET_BOTTLE/re9_focus"
  chmod +x "$TARGET_BOTTLE/re9_focus"
fi
cp "$SCRIPT_DIR/scripts/focus_and_hide_cursor.sh" "$TARGET_BOTTLE/focus_and_hide_cursor.sh"
chmod +x "$TARGET_BOTTLE/focus_and_hide_cursor.sh"
echo "✅ Installed native re9_focus helper & focus_and_hide_cursor.sh (auto-focus window & auto-hide cursor)"

# 3. Configure cxbottle.conf (D3DM_ENABLE_METALFX=0, WINEMSYNC=1, ROSETTA_ADVERTISE_AVX=1)
if [[ -f "$TARGET_BOTTLE/cxbottle.conf" ]]; then
  swift -module-cache-path /tmp/clang-module-cache - "$TARGET_BOTTLE/cxbottle.conf" <<'SWIFT'
import Foundation

let path = CommandLine.arguments[1]
let data = try Data(contentsOf: URL(fileURLWithPath: path))
var text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)

let envSettings: [(String, String)] = [
    ("D3DM_ENABLE_METALFX", "0"),
    ("WINEMSYNC", "1"),
    ("ROSETTA_ADVERTISE_AVX", "1"),
]

if !text.contains("[EnvironmentVariables]") {
    text += "\n[EnvironmentVariables]\n"
}

for (k, v) in envSettings {
    let pattern = "^\"" + NSRegularExpression.escapedPattern(for: k) + "\"\\s*=\\s*\".*?\""
    let regex = try NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines])
    let range = NSRange(text.startIndex..., in: text)
    let replacement = "\"\(k)\" = \"\(v)\""
    if regex.firstMatch(in: text, options: [], range: range) != nil {
        text = regex.stringByReplacingMatches(
            in: text,
            options: [],
            range: range,
            withTemplate: NSRegularExpression.escapedTemplate(for: replacement)
        )
    } else if let headerRange = text.range(of: "[EnvironmentVariables]") {
        text.replaceSubrange(headerRange, with: "[EnvironmentVariables]\n\(replacement)")
    }
}

try text.write(toFile: path, atomically: true, encoding: .utf8)
SWIFT
  echo "✅ Updated cxbottle.conf (D3DM_ENABLE_METALFX=0, WINEMSYNC=1, ROSETTA_ADVERTISE_AVX=1)"
fi

# 4. Configure Bluetooth DualSense controller support in system.reg (DisableHidraw=1)
if [[ -f "$TARGET_BOTTLE/system.reg" ]]; then
  swift -module-cache-path /tmp/clang-module-cache - "$TARGET_BOTTLE/system.reg" <<'SWIFT'
import Foundation

let path = CommandLine.arguments[1]
let data = try Data(contentsOf: URL(fileURLWithPath: path))
var text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)

let section = "[System\\\\CurrentControlSet\\\\Services\\\\winebus]"
if let secRange = text.range(of: section) {
    let nextStart = text.range(of: "\n[", range: secRange.upperBound..<text.endIndex)?.lowerBound
    let blockEnd = nextStart ?? text.endIndex
    var block = String(text[secRange.lowerBound..<blockEnd])
    if block.contains("\"DisableHidraw\"") {
        block = block.replacingOccurrences(
            of: "\"DisableHidraw\"=dword:[0-9a-fA-F]+",
            with: "\"DisableHidraw\"=dword:00000001",
            options: .regularExpression
        )
    } else {
        let trimmed = block.replacingOccurrences(of: "\\s+$", with: "", options: .regularExpression)
        block = trimmed + "\n\"DisableHidraw\"=dword:00000001\n\n"
    }
    text.replaceSubrange(secRange.lowerBound..<blockEnd, with: block)
} else {
    text += "\n\(section) 1700000000\n\"DisableHidraw\"=dword:00000001\n"
}

try text.write(toFile: path, atomically: true, encoding: .utf8)
SWIFT
  echo "✅ Enabled Bluetooth PS5 DualSense controller in system.reg (DisableHidraw=1)"
fi

# 5. Enable RetinaMode="y" in user.reg for crisp Retina text/UI paired with FSR1 Performance
if [[ -f "$TARGET_BOTTLE/user.reg" ]]; then
  swift -module-cache-path /tmp/clang-module-cache - "$TARGET_BOTTLE/user.reg" <<'SWIFT'
import Foundation

let path = CommandLine.arguments[1]
let data = try Data(contentsOf: URL(fileURLWithPath: path))
var text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)

let section = "[Software\\\\Wine\\\\Mac Driver]"
if let secRange = text.range(of: section) {
    let nextStart = text.range(of: "\n[", range: secRange.upperBound..<text.endIndex)?.lowerBound
    let blockEnd = nextStart ?? text.endIndex
    var block = String(text[secRange.lowerBound..<blockEnd])
    let captureRegex = try NSRegularExpression(
        pattern: "^\"CaptureDisplaysForFullscreen\"=\".*?\"\\n?",
        options: [.anchorsMatchLines]
    )
    block = captureRegex.stringByReplacingMatches(
        in: block,
        options: [],
        range: NSRange(block.startIndex..., in: block),
        withTemplate: ""
    )
    if block.contains("\"RetinaMode\"") {
        block = block.replacingOccurrences(
            of: "\"RetinaMode\"=\".*?\"",
            with: "\"RetinaMode\"=\"y\"",
            options: .regularExpression
        )
    } else {
        let trimmed = block.replacingOccurrences(of: "\\s+$", with: "", options: .regularExpression)
        block = trimmed + "\n\"RetinaMode\"=\"y\"\n\n"
    }
    text.replaceSubrange(secRange.lowerBound..<blockEnd, with: block)
}

try text.write(toFile: path, atomically: true, encoding: .utf8)
SWIFT
  echo "✅ Verified Wine Mac Driver settings in user.reg (RetinaMode=\"y\")"
fi

# 6. Apply tuned graphics, upscaling & P-core worker-thread settings in config.ini
CONFIG_INI="$RE9_DIR/config.ini"
P_CORES="$(sysctl -n hw.perflevel0.logicalcpu 2>/dev/null || echo 6)"
[[ "$P_CORES" =~ ^[0-9]+$ ]] || P_CORES=6

if [[ -f "$CONFIG_INI" ]]; then
  swift -module-cache-path /tmp/clang-module-cache - "$CONFIG_INI" "$SCRIPT_DIR/config/config.ini" "$P_CORES" <<'SWIFT'
import Foundation

let targetPath = CommandLine.arguments[1]
let refPath = CommandLine.arguments[2]
let pCores = CommandLine.arguments[3]

func parseSections(_ path: String) throws -> ([String], [String: [(String, String)]]) {
    let data = try Data(contentsOf: URL(fileURLWithPath: path))
    let text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
    var sections: [String: [(String, String)]] = [:]
    var order: [String] = []
    var current: String? = nil

    for raw in text.components(separatedBy: .newlines) {
        let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if line.isEmpty { continue }
        if line.hasPrefix("[") && line.hasSuffix("]") {
            current = line
            if sections[line] == nil {
                sections[line] = []
                order.append(line)
            }
        } else if let cur = current, let eq = line.firstIndex(of: "=") {
            let k = String(line[..<eq])
            let v = String(line[line.index(after: eq)...])
            sections[cur, default: []].append((k, v))
        }
    }
    return (order, sections)
}

var (tOrder, tSec) = try parseSections(targetPath)
let (_, rSec) = try parseSections(refPath)

var bestMode: String? = nil
if let displayEntries = tSec["[Render/Display]"] {
    let modeRegex = try NSRegularExpression(
        pattern: "^DisplayMode(\\d+)_(Width|Height|RefreshRateNumerator|RefreshRateDenominator)$"
    )
    var modes: [Int: [String: Int]] = [:]
    for (k, v) in displayEntries {
        let range = NSRange(k.startIndex..., in: k)
        if let m = modeRegex.firstMatch(in: k, options: [], range: range),
           let r1 = Range(m.range(at: 1), in: k),
           let r2 = Range(m.range(at: 2), in: k),
           let idx = Int(k[r1]),
           let intVal = Int(v) {
            modes[idx, default: [:]][String(k[r2])] = intVal
        }
    }
    var candidates: [(pref: Int, area: Int, hz: Double, idx: Int)] = []
    for (idx, info) in modes {
        let w = info["Width"] ?? 0
        let h = info["Height"] ?? 0
        let num = info["RefreshRateNumerator"] ?? 60000
        let den = max(info["RefreshRateDenominator"] ?? 1000, 1)
        let hz = Double(num) / Double(den)
        if w >= 1280 && w <= 1920 && h >= 720 {
            let pref = (w == 1920 && h == 1200) ? 2 : ((w == 1512 && h == 982) ? 1 : 0)
            candidates.append((pref, w * h, hz, idx))
        }
    }
    if let best = candidates.max(by: { ($0.pref, $0.area, $0.hz, $0.idx) < ($1.pref, $1.area, $1.hz, $1.idx) }) {
        bestMode = String(best.idx)
    }
}

for sec in ["[GameOption]", "[Render]", "[RenderConfig]", "[RenderDeviceDirectX12]"] {
    if let entries = rSec[sec] {
        var updated: [(String, String)] = []
        for (k, v) in entries {
            if sec == "[Render]" && k == "ParallelBuildProcessorCount" {
                updated.append((k, pCores))
            } else if sec == "[RenderConfig]" && k == "FullScreenDisplayMode", let bm = bestMode {
                updated.append((k, bm))
            } else {
                updated.append((k, v))
            }
        }
        tSec[sec] = updated
        if !tOrder.contains(sec) {
            tOrder.append(sec)
        }
    }
}

var outLines: [String] = []
for sec in tOrder {
    outLines.append(sec)
    for (k, v) in tSec[sec] ?? [] {
        outLines.append("\(k)=\(v)")
    }
}

let output = outLines.joined(separator: "\r\n") + "\r\n"
try output.write(toFile: targetPath, atomically: true, encoding: .utf8)
SWIFT
  echo "✅ Applied optimized graphics, FullScreen cursor capture & P-core ($P_CORES) profile in config.ini"
else
  cp "$SCRIPT_DIR/config/config.ini" "$CONFIG_INI"
  echo "✅ Installed default optimized config.ini"
fi

# 7. Configure CrossOver bottle launcher (cxmenu.conf & cxmenu_macosx.plist)
ICON_PATH="$(find "$TARGET_BOTTLE/windata/cxmenu/icons/hicolor/256x256" -name "*re9*.png" 2>/dev/null | head -n 1)"
[[ -z "$ICON_PATH" ]] && ICON_PATH="24AE_re9.0"

RAW_CMD="sh -c 'sh \\\"$TARGET_BOTTLE/focus_and_hide_cursor.sh\\\" & cd \\\"$RE9_DIR\\\" && exec \\\"$CX_BIN/wine\\\" --bottle \\\"$BOTTLE_NAME\\\" --check --wait-children \\\"$RE9_EXE\\\"'"

cat > "$TARGET_BOTTLE/cxmenu.conf" <<EOF
[Desktop.C^3A_users_crossover_Desktop/Resident Evil Requiem.lnk]
"Type" = "raw"
"Command" = "$RAW_CMD"
"Icon" = "$ICON_PATH"
"Shortcut" = "re9"
"Mode" = "install"
"StartupWMClass" = "re9.exe"

[StartMenu.C^3A_users_crossover_AppData_Roaming_Microsoft_Windows_Start+Menu/Resident Evil Requiem.lnk]
"Type" = "raw"
"Command" = "$RAW_CMD"
"Icon" = "$ICON_PATH"
"Shortcut" = "re9"
"Mode" = "install"
"StartupWMClass" = "re9.exe"
EOF

if [[ -f "$TARGET_BOTTLE/cxbottle.conf" ]]; then
  sed -i '' 's/"MenuMode" = "frozen"/"MenuMode" = "install"/g' "$TARGET_BOTTLE/cxbottle.conf"
fi

"$CX_BIN/cxmenu" --bottle "$BOTTLE_NAME" --install >/dev/null 2>&1 || true

if [[ -f "$TARGET_BOTTLE/cxbottle.conf" ]]; then
  sed -i '' 's/"MenuMode" = "install"/"MenuMode" = "frozen"/g' "$TARGET_BOTTLE/cxbottle.conf"
fi

echo "✅ Configured CrossOver launcher ('Resident Evil Requiem' + Auto-Focus + Cursor Hide)"
echo ""
echo "🎉 Done! Launch 'Resident Evil Requiem' directly from CrossOver."
